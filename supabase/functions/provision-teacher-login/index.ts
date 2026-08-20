import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const headers = {
  'Content-Type': 'application/json',
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

/** Admin-only staff login provisioning. The link to staff.profile_id is what
 * makes Admin subject/class assignments appear in that teacher's portal. */
Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers })
  if (request.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'POST required' }), { status: 405, headers })
  }
  const url = Deno.env.get('SUPABASE_URL')!
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  const token = request.headers.get('Authorization')
  if (!token) return new Response(JSON.stringify({ error: 'Sign in required' }), { status: 401, headers })

  const callerClient = createClient(url, anonKey, { global: { headers: { Authorization: token } } })
  const { data: { user: caller } } = await callerClient.auth.getUser()
  if (!caller) return new Response(JSON.stringify({ error: 'Invalid session' }), { status: 401, headers })

  const admin = createClient(url, serviceKey)
  const { data: callerProfile } = await admin
    .from('profiles').select('school_id, role').eq('id', caller.id).single()
  if (!callerProfile || callerProfile.role !== 'admin') {
    return new Response(JSON.stringify({ error: 'Only an administrator can provision a teacher login' }), { status: 403, headers })
  }

  const body = await request.json()
  const staffId = String(body.staffId ?? '')
  const temporaryPassword = String(body.temporaryPassword ?? '')
  if (!staffId || temporaryPassword.length < 10) {
    return new Response(JSON.stringify({ error: 'Staff ID and a temporary password of at least 10 characters are required' }), { status: 400, headers })
  }

  const { data: staff } = await admin.from('staff')
    .select('id, school_id, full_name, email, profile_id, status')
    .eq('id', staffId).eq('school_id', callerProfile.school_id).is('deleted_at', null).single()
  if (!staff || staff.status !== 'active' || !staff.email) {
    return new Response(JSON.stringify({ error: 'Active staff member with an email is required' }), { status: 404, headers })
  }
  if (staff.profile_id) {
    return new Response(JSON.stringify({ error: 'This teacher already has a login account' }), { status: 409, headers })
  }

  const { data: created, error } = await admin.auth.admin.createUser({
    email: staff.email,
    password: temporaryPassword,
    email_confirm: true,
    user_metadata: { full_name: staff.full_name, school_id: staff.school_id, app_role: 'teacher' },
  })
  if (error || !created.user) return new Response(JSON.stringify({ error: error?.message ?? 'Could not create login account' }), { status: 400, headers })

  const profile = { id: created.user.id, school_id: staff.school_id, full_name: staff.full_name, email: staff.email, role: 'teacher', needs_password_change: true }
  // Some projects have an auth.users trigger which has already created this
  // profile row. Upsert keeps provisioning idempotent in both configurations.
  const { error: profileError } = await admin.from('profiles').upsert(profile, { onConflict: 'id' })
  if (!profileError) {
    const { error: linkError } = await admin.from('staff').update({ profile_id: created.user.id }).eq('id', staff.id)
    if (!linkError) return new Response(JSON.stringify({ email: staff.email, profileId: created.user.id }), { status: 201, headers })
  }
  await admin.auth.admin.deleteUser(created.user.id)
  return new Response(JSON.stringify({ error: profileError?.message ?? 'Could not link teacher login' }), { status: 500, headers })
})
