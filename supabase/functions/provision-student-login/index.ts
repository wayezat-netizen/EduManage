import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

/**
 * Creates the Auth identity for an admitted student.  This function is the
 * only place that may create `roll_no@student.com` accounts: the service-role
 * key stays in Supabase Functions and is never sent to Flutter.
 */
const corsHeaders = {
  'Content-Type': 'application/json',
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }
  if (request.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'POST required' }), { status: 405, headers: corsHeaders })
  }

  const url = Deno.env.get('SUPABASE_URL')!
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  const token = request.headers.get('Authorization')
  if (!token) return new Response(JSON.stringify({ error: 'Sign in required' }), { status: 401, headers: corsHeaders })

  const callerClient = createClient(url, anonKey, { global: { headers: { Authorization: token } } })
  const { data: { user: caller }, error: callerError } = await callerClient.auth.getUser()
  if (callerError || !caller) return new Response(JSON.stringify({ error: 'Invalid session' }), { status: 401, headers: corsHeaders })

  const admin = createClient(url, serviceKey)
  const { data: callerProfile, error: profileError } = await admin
    .from('profiles').select('school_id, role').eq('id', caller.id).single()
  if (profileError || callerProfile?.role !== 'admin') {
    return new Response(JSON.stringify({ error: 'Only an administrator can provision a student login' }), { status: 403, headers: corsHeaders })
  }

  const body = await request.json()
  const studentId = String(body.studentId ?? '')
  const temporaryPassword = String(body.temporaryPassword ?? '')
  if (!studentId || temporaryPassword.length < 10) {
    return new Response(JSON.stringify({ error: 'Student ID and a temporary password of at least 10 characters are required' }), { status: 400, headers: corsHeaders })
  }

  const { data: student, error: studentError } = await admin
    .from('students').select('id, school_id, full_name, roll_no, profile_id, login_email')
    .eq('id', studentId).eq('school_id', callerProfile.school_id).is('deleted_at', null).single()
  if (studentError || !student || student.roll_no == null) {
    return new Response(JSON.stringify({ error: 'Student not found or does not have a roll number' }), { status: 404, headers: corsHeaders })
  }
  if (student.profile_id) {
    return new Response(JSON.stringify({ error: 'This student already has a login account' }), { status: 409, headers: corsHeaders })
  }

  const email = `${student.roll_no}@student.com`.toLowerCase()
  const { data: created, error: createError } = await admin.auth.admin.createUser({
    email,
    password: temporaryPassword,
    email_confirm: true,
    user_metadata: { full_name: student.full_name, school_id: student.school_id, app_role: 'student' },
  })
  if (createError || !created.user) {
    return new Response(JSON.stringify({ error: createError?.message ?? 'Could not create login account' }), { status: 400, headers: corsHeaders })
  }

  const profile = {
    id: created.user.id,
    school_id: student.school_id,
    full_name: student.full_name,
    email,
    role: 'student',
    needs_password_change: true,
  }
  // An auth.users trigger may already have created a profile row. Upsert is
  // safe for both triggered and non-triggered projects.
  const { error: insertError } = await admin.from('profiles').upsert(profile, { onConflict: 'id' })
  if (!insertError) {
    const { error: linkError } = await admin.from('students').update({
      profile_id: created.user.id,
      login_email: email,
    }).eq('id', student.id)
    if (!linkError) return new Response(JSON.stringify({ email, profileId: created.user.id }), { status: 201, headers: corsHeaders })
  }

  // Do not leave an unlinked authentication account behind if the DB write fails.
  await admin.auth.admin.deleteUser(created.user.id)
  return new Response(JSON.stringify({ error: insertError?.message ?? 'Could not link the login account' }), { status: 500, headers: corsHeaders })
})
