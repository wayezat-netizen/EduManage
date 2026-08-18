import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

/** Re-authenticates the caller, changes their password, then clears the
 * server-owned forced-change flag in one trusted server operation. */
Deno.serve(async (request) => {
  if (request.method !== 'POST') return new Response(JSON.stringify({ error: 'POST required' }), { status: 405, headers: { 'Content-Type': 'application/json' } })
  const url = Deno.env.get('SUPABASE_URL')!
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  const token = request.headers.get('Authorization')
  if (!token) return new Response(JSON.stringify({ error: 'Sign in required' }), { status: 401 })

  const sessionClient = createClient(url, anonKey, { global: { headers: { Authorization: token } } })
  const { data: { user }, error: userError } = await sessionClient.auth.getUser()
  if (userError || !user?.email) return new Response(JSON.stringify({ error: 'Invalid session' }), { status: 401 })
  const { oldPassword, newPassword } = await request.json()
  if (typeof oldPassword !== 'string' || typeof newPassword !== 'string' || newPassword.length < 10) {
    return new Response(JSON.stringify({ error: 'A current password and a new password of at least 10 characters are required' }), { status: 400 })
  }

  // Verifies the current password without changing the caller's Flutter session.
  const verifier = createClient(url, anonKey)
  const { error: signInError } = await verifier.auth.signInWithPassword({ email: user.email, password: oldPassword })
  if (signInError) return new Response(JSON.stringify({ error: 'Current password is incorrect' }), { status: 400 })

  const admin = createClient(url, serviceKey)
  const { error: updateError } = await admin.auth.admin.updateUserById(user.id, { password: newPassword })
  if (updateError) return new Response(JSON.stringify({ error: updateError.message }), { status: 400 })
  const { error: profileError } = await admin.from('profiles').update({ needs_password_change: false }).eq('id', user.id)
  if (profileError) return new Response(JSON.stringify({ error: profileError.message }), { status: 500 })
  return new Response(JSON.stringify({ ok: true }), { headers: { 'Content-Type': 'application/json' } })
})
