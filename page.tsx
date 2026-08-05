'use client';
import { createBrowserClient } from '@supabase/ssr';
import { useState } from 'react';
import { useSearchParams } from 'next/navigation';
export default function AuthPage() {
  const [email, setEmail] = useState(''); const [message, setMessage] = useState(''); const params = useSearchParams();
  async function submit(e: React.FormEvent) { e.preventDefault(); const client = createBrowserClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!); const { error } = await client.auth.signInWithOtp({ email, options: { emailRedirectTo: `${location.origin}/auth/confirm` } }); setMessage(error ? error.message : 'Check your email for the secure sign-in link. MFA is required before control access.'); }
  return <main><h1>Owner sign-in</h1><p>{params.get('error') === 'mfa_required' ? 'Enroll and verify MFA in Supabase Auth before accessing controls.' : 'Only pre-provisioned owner accounts may access Evergreen.'}</p><form onSubmit={submit} className="card"><label>Email<input type="email" required value={email} onChange={e => setEmail(e.target.value)} /></label><button className="safe">Send sign-in link</button>{message && <p>{message}</p>}</form></main>;
}
