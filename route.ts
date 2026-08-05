import { createServerClient } from '@supabase/ssr';
import { NextResponse } from 'next/server';

export async function GET(request: Request) {
  const url = new URL(request.url);
  const code = url.searchParams.get('code');
  const response = NextResponse.redirect(new URL('/emergency-control', url.origin));
  if (!code) return NextResponse.redirect(new URL('/auth?error=invalid_link', url.origin));
  const supabase = createServerClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    cookies: { getAll: () => request.headers.get('cookie')?.split('; ').map(value => { const [name, ...parts] = value.split('='); return { name, value: parts.join('=') }; }) ?? [], setAll: values => values.forEach(({ name, value, options }) => response.cookies.set(name, value, options)) }
  });
  const { error } = await supabase.auth.exchangeCodeForSession(code);
  return error ? NextResponse.redirect(new URL('/auth?error=invalid_link', url.origin)) : response;
}
