"use client";

import { useState, type ReactNode } from "react";

export const pct = (v: number | null) => (v === null ? "–" : `${Math.round(v)}%`);

type Tip = { x: number; y: number; body: ReactNode } | null;

/** One tooltip for a chart; spread `tip(content)` on each mark's hit area. */
function useTip() {
  const [at, setAt] = useState<Tip>(null);
  const tip = (body: ReactNode) => ({
    tabIndex: 0,
    onPointerMove: (e: React.PointerEvent) => setAt({ x: e.clientX, y: e.clientY, body }),
    onPointerLeave: () => setAt(null),
    onFocus: (e: React.FocusEvent) => {
      const r = e.currentTarget.getBoundingClientRect();
      setAt({ x: r.left + r.width / 2, y: r.top, body });
    },
    onBlur: () => setAt(null),
  });
  const node = at && (
    <div className="tip" role="status"
      style={{ left: Math.min(at.x + 12, window.innerWidth - 220), top: at.y + 14 }}>
      {at.body}
    </div>
  );
  return { tip, node };
}

export type Bar = { label: string; value: number | null; detail: string };

/** Horizontal bars, 0-100%, with the pass mark as a dashed line. */
export function AverageBars({ bars, pass }: { bars: Bar[]; pass: number }) {
  const { tip, node } = useTip();
  return (
    <div className="bars">
      {bars.map((b) => (
        <div className="bar-row" key={b.label} aria-label={`${b.label}: ${pct(b.value)}`}
          {...tip(<><strong>{b.label}</strong><span>Average {pct(b.value)}</span><span>{b.detail}</span></>)}>
          <span className="bar-label">{b.label}</span>
          <span className="bar-plot">
            {b.value !== null && <span className="bar" style={{ width: `${b.value}%` }} />}
            {b.value !== null && <span className="bar-value" style={{ left: `${b.value}%` }}>{pct(b.value)}</span>}
            <i className="pass-line" style={{ left: `${pass}%` }} />
          </span>
        </div>
      ))}
      <div className="bar-row axis" aria-hidden>
        <span className="bar-label" />
        <span className="bar-plot"><em style={{ left: `${pass}%` }}>Pass mark {pass}%</em></span>
      </div>
      {node}
    </div>
  );
}

/** How many papers fall in each 10% band. */
export function Distribution({ bins, pass }: { bins: number[]; pass: number }) {
  const { tip, node } = useTip();
  const top = Math.max(...bins, 1);
  const step = [1, 2, 5, 10, 20, 25, 50, 100, 200, 500, 1000, 2000].find((s) => top / s <= 4) ?? top;
  const max = Math.ceil(top / step) * step;
  const ticks = Array.from({ length: max / step + 1 }, (_, i) => i * step);
  return (
    <div className="dist">
      <div className="dist-plot">
        {ticks.map((t) => (
          <div className="grid" key={t} style={{ bottom: `${(t / max) * 100}%` }}><span>{t}</span></div>
        ))}
        <div className="cols">
          {bins.map((n, i) => {
            const band = i === 9 ? "90–100%" : `${i * 10}–${i * 10 + 9}%`;
            return (
              <div className="col-hit" key={i} aria-label={`${band}: ${n} papers`}
                {...tip(<><strong>{band}</strong><span>{n} {n === 1 ? "paper" : "papers"}</span></>)}>
                <div className="col" style={{ height: `${(n / max) * 100}%` }} />
              </div>
            );
          })}
          <i className="pass-line" style={{ left: `${pass}%` }}><em>Pass mark {pass}%</em></i>
        </div>
      </div>
      <div className="dist-x" aria-hidden>
        {[0, 20, 40, 60, 80, 100].map((v) => <span key={v} style={{ left: `${v}%` }}>{v}%</span>)}
      </div>
      {node}
    </div>
  );
}
