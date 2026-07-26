// Supabase Edge Function: create-nurse
//
// Called by a head_nurse from the app to create a new nurse account.
// Runs with the service role key (never exposed to the client) so it can
// create an auth.users row, then inserts the matching profiles row.
//
// Deploy: supabase functions deploy create-nurse

import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return jsonResponse({ error: 'Yetkilendirme başlığı eksik' }, 401);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    // Client scoped to the caller's JWT, used only to identify who is calling.
    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user: caller },
      error: callerError,
    } = await callerClient.auth.getUser();

    if (callerError || !caller) {
      return jsonResponse({ error: 'Geçersiz oturum' }, 401);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: callerProfile, error: profileError } = await adminClient
      .from('profiles')
      .select('role, ward_id')
      .eq('id', caller.id)
      .single();

    if (profileError || !callerProfile) {
      return jsonResponse({ error: 'Profil bulunamadı' }, 403);
    }

    if (callerProfile.role !== 'head_nurse') {
      return jsonResponse({ error: 'Bu işlem için baş hemşire yetkisi gerekli' }, 403);
    }

    const { email, password, fullName } = await req.json();

    if (!email || !password || !fullName) {
      return jsonResponse({ error: 'email, password ve fullName zorunludur' }, 400);
    }
    if (typeof password !== 'string' || password.length < 6) {
      return jsonResponse({ error: 'Şifre en az 6 karakter olmalı' }, 400);
    }

    const { data: created, error: createError } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });

    if (createError || !created.user) {
      return jsonResponse({ error: createError?.message ?? 'Kullanıcı oluşturulamadı' }, 400);
    }

    const { error: insertError } = await adminClient.from('profiles').insert({
      id: created.user.id,
      full_name: fullName,
      role: 'nurse',
      ward_id: callerProfile.ward_id,
    });

    if (insertError) {
      // Roll back the auth user so we don't leave an orphaned account.
      await adminClient.auth.admin.deleteUser(created.user.id);
      return jsonResponse({ error: insertError.message }, 400);
    }

    return jsonResponse({ id: created.user.id }, 200);
  } catch (err) {
    return jsonResponse({ error: (err as Error).message }, 500);
  }
});

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
