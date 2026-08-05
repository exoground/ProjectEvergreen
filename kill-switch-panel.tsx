'use client';
import { createBrowserClient } from '@supabase/ssr';
import { useState } from 'react';
type Scope = 'all' | 'customer_communications' | 'sales_outreach' | 'marketing_publishing';
const labels: Record<Scope,string> = { all: 'Pause all AI actions', customer_communications: 'Pause customer communications', sales_outreach: 'Pause sales outreach', marketing_publishing: 'Pause marketing publishing' };
export default function KillSwitchPanel({ initial }: { initial: Record<Scope, boolean> }) {
 const [state, setState] = useState(initial); const [busy, setBusy] = useState<Scope | null>(null);
 async function set(scope: Scope, active: boolean) { if (!active && !window.confirm(`Resume ${labels[scope]}? This re-enables future work only.`)) return; setBusy(scope); const client = createBrowserClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!); const { data: { user } } = await client.auth.getUser(); const { error } = await client.schema('system').from('kill_switch').update({ active, activated_by: user?.id, activated_at: new Date().toISOString() }).eq('scope', scope); if (!error) setState({ ...state, [scope]: active }); setBusy(null); }
 return <section>{(Object.keys(labels) as Scope[]).map(scope => <div className="card" key={scope}><h2>{labels[scope]}</h2><p>Status: <strong>{state[scope] ? 'PAUSED' : 'RUNNING'}</strong></p><button disabled={busy === scope} className={state[scope] ? 'safe' : 'danger'} onClick={() => set(scope, !state[scope])}>{state[scope] ? 'Resume scope' : 'Pause now'}</button></div>)}</section>;
}
