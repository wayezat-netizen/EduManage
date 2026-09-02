import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

/**
 * Resets one or more existing student Auth accounts for the caller's school.
 * Passwords are supplied only for this request and are never written to a
 * public table. Passing no studentIds resets every provisioned student login.
 */
const corsHeaders = {
  'Content-Type': 'application/json',
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

const validTemporaryPassword = (password: string) =>
  password.length >= 10 &&
  /[a-z]/.test(password) &&
  /[A-Z]/.test(password) &&
  /\d/.test(password) &&
  /[^A-Za-z0-9]/.test(password)

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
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
    return new Response(JSON.stringify({ error: 'Only an administrator can reset student passwords' }), { status: 403, headers: corsHeaders })
  }

  const body = await request.json()
  const temporaryPassword = String(body.temporaryPassword ?? '')
  if (!validTemporaryPassword(temporaryPassword)) {
    return new Response(JSON.stringify({ error: 'Use 10+ characters including upper/lowercase letters, a number, and a symbol' }), { status: 400, headers: corsHeaders })
  }
  const requestedIds = body.studentIds
  if (requestedIds !== undefined && (!Array.isArray(requestedIds) || requestedIds.some((id) => typeof id !== 'string' || !id))) {
    return new Response(JSON.stringify({ error: 'studentIds must be an array of student IDs' }), { status: 400, headers: corsHeaders })
  }
  const studentIds = requestedIds === undefined ? null : [...new Set(requestedIds as string[])]
  if (studentIds?.length === 0) {
    return new Response(JSON.stringify({ error: 'Select at least one student' }), { status: 400, headers: corsHeaders })
  }

  let query = admin
    .from('students')
    .select('id, profile_id')
    .eq('school_id', callerProfile.school_id)
    .is('deleted_at', null)
  if (studentIds) query = query.in('id', studentIds)
  const { data: students, error: studentsError } = await query
  if (studentsError) return new Response(JSON.stringify({ error: studentsError.message }), { status: 500, headers: corsHeaders })

  const accountIds = (students ?? [])
    .map((student) => student.profile_id as string | null)
    .filter((id): id is string => id !== null)
  const skipped = (students ?? []).length - accountIds.length
  const failures: string[] = []
  const resetIds: string[] = []
  // A modest batch size avoids auth-admin rate bursts for a whole-school reset.
  for (let i = 0; i < accountIds.length; i += 10) {
    const batch = accountIds.slice(i, i + 10)
    const results = await Promise.all(batch.map(async (id) => ({ id, result: await admin.auth.admin.updateUserById(id, { password: temporaryPassword }) })))
    for (const { id, result } of results) {
      if (result.error) failures.push(id)
      else resetIds.push(id)
    }
  }

  if (resetIds.length > 0) {
    const { error: flagError } = await admin.from('profiles')
      .update({ needs_password_change: true })
      .in('id', resetIds)
    if (flagError) return new Response(JSON.stringify({ error: flagError.message }), { status: 500, headers: corsHeaders })
  }
  return new Response(JSON.stringify({ resetCount: resetIds.length, skippedCount: skipped, failedCount: failures.length }), { headers: corsHeaders })
})
