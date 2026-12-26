import type { ReactNode } from "react";

/** A section's heading on the landing page. */
export function SectionHeading({
  eyebrow,
  title,
  children,
}: {
  eyebrow: string;
  title: string;
  children?: ReactNode;
}) {
  return (
    <div className="mx-auto max-w-2xl text-center">
      <p className="eyebrow">{eyebrow}</p>
      <h2 className="mt-3 text-3xl font-semibold tracking-tight text-balance text-slate-900 sm:text-4xl dark:text-white">
        {title}
      </h2>
      {children ? (
        <p className="mt-4 text-pretty text-slate-600 dark:text-slate-400">
          {children}
        </p>
      ) : null}
    </div>
  );
}
