import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Content-Type': 'application/json',
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

type ImportRow = {
  classLabel: string
  sectionLabel?: string | null
  rollNumber: number
  fullName: string
  fatherName: string
}

const normalize = (value: string) => value.trim().replace(/\s+/g, ' ')

function gradeLabel(value: string): string | null {
  const token = normalize(value).replace(/^(class|grade)\s+/i, '').toUpperCase()
  const roman: Record<string, number> = {
    I: 1, II: 2, III: 3, IV: 4, V: 5, VI: 6,
    VII: 7, VIII: 8, IX: 9, X: 10, XI: 11, XII: 12,
  }
  const number = Number(token) || roman[token]
  return Number.isInteger(number) && number >= 1 && number <= 12 ? `Class ${number}` : null
}

function curriculum(grade: string) {
  const level = Number(grade.replace('Class ', ''))
  if (level <= 5) return 'junior'
  if (level <= 8) return 'middle'
  return 'board'
}

function sectionLabel(value: unknown): string | null {
  const normalized = normalize(String(value ?? '')).toUpperCase()
  return normalized && /^[A-Z0-9 -]{1,20}$/.test(normalized) ? normalized : null
}

function placementKey(grade: string, section: string | null) {
  return `${grade}|${section ?? ''}`
}

function importKey(campus: string, grade: string, section: string | null, name: string, father: string) {
  return ['v1', campus, grade, section ?? '', normalize(name).toLowerCase(), normalize(father).toLowerCase()].join('|')
}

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
  const { data: profile, error: profileError } = await admin
    .from('profiles').select('school_id, role').eq('id', caller.id).single()
  if (profileError || !profile?.school_id || profile.role !== 'admin') {
    return new Response(JSON.stringify({ error: 'Only an administrator can import enrolment.' }), { status: 403, headers: corsHeaders })
  }

  const body = await request.json()
  const campus = body.campus === 'Girls Campus' ? 'Girls Campus' : body.campus === 'Boys Campus' ? 'Boys Campus' : null
  const rawRows = Array.isArray(body.rows) ? body.rows as ImportRow[] : []
  if (!campus || rawRows.length === 0 || rawRows.length > 2000) {
    return new Response(JSON.stringify({ error: 'Choose a campus and provide between 1 and 2,000 student rows.' }), { status: 400, headers: corsHeaders })
  }

  const rows = rawRows.map((row) => ({
    grade: gradeLabel(String(row.classLabel ?? '')),
    fullName: normalize(String(row.fullName ?? '')),
    fatherName: normalize(String(row.fatherName ?? '')),
    section: sectionLabel(row.sectionLabel),
  }))
  if (rows.some((row) => !row.grade || !row.fullName)) {
    return new Response(JSON.stringify({ error: 'Every row needs a valid Class/Grade 1–12 and student name.' }), { status: 400, headers: corsHeaders })
  }

  const { data: rollRow, error: rollError } = await admin
    .from('students').select('roll_no').eq('school_id', profile.school_id)
    .is('deleted_at', null).order('roll_no', { ascending: false }).limit(1).maybeSingle()
  if (rollError) return new Response(JSON.stringify({ error: rollError.message }), { status: 500, headers: corsHeaders })
  let nextRoll = Number(rollRow?.roll_no ?? 0) + 1

  const placementByKey = new Map<string, { sectionId: string, classId: string }>()
  for (const placement of [...new Map(rows.map((row) => [placementKey(row.grade!, row.section), row])).values()]) {
    const grade = placement.grade!
    let { data: schoolClass, error: classError } = await admin
      .from('classes').select('id').eq('school_id', profile.school_id).eq('name', grade)
      .is('deleted_at', null).maybeSingle()
    if (classError) return new Response(JSON.stringify({ error: classError.message }), { status: 500, headers: corsHeaders })
    if (!schoolClass) {
      const created = await admin.from('classes').insert({
        school_id: profile.school_id, name: grade, curriculum_type: curriculum(grade),
      }).select('id').single()
      if (created.error) return new Response(JSON.stringify({ error: created.error.message }), { status: 500, headers: corsHeaders })
      schoolClass = created.data
    }
    let sectionQuery = admin
      .from('sections').select('id').eq('school_id', profile.school_id).eq('class_id', schoolClass.id)
      .eq('campus', campus).is('deleted_at', null)
    sectionQuery = placement.section == null
      ? sectionQuery.is('section_code', null)
      : sectionQuery.eq('section_code', placement.section)
    let { data: section, error: sectionError } = await sectionQuery.maybeSingle()
    if (sectionError) return new Response(JSON.stringify({ error: sectionError.message }), { status: 500, headers: corsHeaders })
    if (!section) {
      const created = await admin.from('sections').insert({
        school_id: profile.school_id,
        class_id: schoolClass.id,
        class_name: grade,
        name: `${grade}${placement.section ? ` ${placement.section}` : ''} — ${campus}`,
        campus,
        section_code: placement.section,
        curriculum_type: curriculum(grade),
      }).select('id').single()
      if (created.error) return new Response(JSON.stringify({ error: created.error.message }), { status: 500, headers: corsHeaders })
      section = created.data
    }
    placementByKey.set(placementKey(grade, placement.section), { sectionId: section.id, classId: schoolClass.id })
  }

  const seen = new Set<string>()
  const candidates = rows.filter((row) => {
    const key = importKey(campus, row.grade!, row.section, row.fullName, row.fatherName)
    if (seen.has(key)) return false
    seen.add(key)
    return true
  })
  const keys = candidates.map((row) => importKey(campus, row.grade!, row.section, row.fullName, row.fatherName))
  const existing = new Set<string>()
  for (let index = 0; index < keys.length; index += 200) {
    const found = await admin.from('students').select('import_key').eq('school_id', profile.school_id)
      .in('import_key', keys.slice(index, index + 200)).is('deleted_at', null)
    if (found.error) return new Response(JSON.stringify({ error: found.error.message }), { status: 500, headers: corsHeaders })
    for (const student of found.data ?? []) existing.add(student.import_key)
  }
  const newRows = candidates.filter((row) => !existing.has(importKey(campus, row.grade!, row.section, row.fullName, row.fatherName)))
  const gender = campus === 'Boys Campus' ? 'Male' : 'Female'
  for (let index = 0; index < newRows.length; index += 200) {
    const batch = newRows.slice(index, index + 200).map((row) => ({
      school_id: profile.school_id,
      class_id: placementByKey.get(placementKey(row.grade!, row.section))!.classId,
      section_id: placementByKey.get(placementKey(row.grade!, row.section))!.sectionId,
      roll_no: nextRoll++,
      full_name: row.fullName,
      guardian_name: row.fatherName || null,
      gender,
      status: 'active',
      admission_date: new Date().toISOString().slice(0, 10),
      import_key: importKey(campus, row.grade!, row.section, row.fullName, row.fatherName),
    }))
    const inserted = await admin.from('students').insert(batch)
    if (inserted.error) return new Response(JSON.stringify({ error: inserted.error.message }), { status: 500, headers: corsHeaders })
  }

  return new Response(JSON.stringify({
    inserted: newRows.length,
    skipped: rawRows.length - newRows.length,
    sectionCount: placementByKey.size,
  }), { status: 201, headers: corsHeaders })
})
