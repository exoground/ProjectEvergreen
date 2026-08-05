import { redirect } from 'next/navigation';
import { createClient } from './supabase-server';

export async function requireMfaOwner() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/auth');
  const { data: assurance } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
  if (assurance?.currentLevel !== 'aal2') redirect('/auth?error=mfa_required');
  const { data: profile } = await supabase.schema('core').from('users').select('role').eq('id', user.id).single();
  if (profile?.role !== 'owner') redirect('/auth?error=owner_required');
  return { supabase, user };
}
