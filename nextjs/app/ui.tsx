"use client";

import { useActionState, useTransition, type ReactNode } from "react";
import type { ActionState } from "./(admin)/actions";

/** A form that posts to a server action and shows what happened under it. */
export function ActionForm({
  action, submit, children, className = "form",
}: {
  action: (s: ActionState, f: FormData) => Promise<ActionState>;
  submit: string;
  children: ReactNode;
  className?: string;
}) {
  const [state, run, pending] = useActionState(action, {});
  return (
    <form action={run} className={className}>
      {children}
      <button className="primary" disabled={pending}>{pending ? "Working…" : submit}</button>
      <Outcome state={state} />
    </form>
  );
}

export function Outcome({ state }: { state: ActionState }) {
  if (state.error) return <p className="msg bad" role="alert">{state.error}</p>;
  if (state.problems?.length) {
    return (
      <div className="msg bad" role="alert">
        <p>Nothing was saved. Fix these in the file, then choose it again:</p>
        <ul>{state.problems.slice(0, 20).map((p) => <li key={p}>{p}</li>)}</ul>
        {state.problems.length > 20 && <p>…and {state.problems.length - 20} more.</p>}
      </div>
    );
  }
  if (state.ok) return <p className="msg ok" role="status">{state.ok}</p>;
  return null;
}

/** A small button for one action, asking first when [confirm] is given. */
export function ActButton({
  action, label, confirm, className = "link",
}: {
  action: () => Promise<unknown>;
  label: string;
  confirm?: string;
  className?: string;
}) {
  const [pending, start] = useTransition();
  return (
    <button
      type="button"
      className={className}
      disabled={pending}
      onClick={() => {
        if (confirm && !window.confirm(confirm)) return;
        start(async () => {
          const r = (await action()) as ActionState | undefined;
          if (r?.error) window.alert(r.error);
        });
      }}
    >
      {pending ? "…" : label}
    </button>
  );
}
