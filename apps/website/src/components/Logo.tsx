/** rrmobile's mark: a phone whose screen holds a replay arrow. */
export function LogoMark({ className = "size-8" }: { className?: string }) {
  return (
    <svg viewBox="0 0 32 32" className={className} aria-hidden>
      <rect
        x="1"
        y="1"
        width="30"
        height="30"
        rx="9"
        className="fill-brand-400"
      />
      <rect
        x="9.5"
        y="5.5"
        width="13"
        height="21"
        rx="3.5"
        className="fill-none stroke-brand-950"
        strokeWidth="2"
      />
      <path
        d="M18.6 13.4a3.4 3.4 0 1 0 .3 3.6"
        className="fill-none stroke-brand-950"
        strokeWidth="1.8"
        strokeLinecap="round"
      />
      <path
        d="M19.4 10.9v2.9h-2.9"
        className="fill-none stroke-brand-950"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

export function Logo() {
  return (
    <span className="flex items-center gap-2.5 text-[1.05rem] font-semibold tracking-tight text-slate-900 dark:text-white">
      <LogoMark />
      rrmobile
    </span>
  );
}
