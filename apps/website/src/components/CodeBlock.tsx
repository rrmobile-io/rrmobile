/** A dark panel of code, with the file or format it comes from as its title. */
export function CodeBlock({ title, code }: { title: string; code: string }) {
  return (
    <figure className="flex h-full min-w-0 flex-col overflow-hidden rounded-2xl bg-slate-950 ring-1 ring-slate-800">
      <figcaption className="flex items-center gap-2 border-b border-slate-800 px-4 py-2.5 text-xs font-medium text-slate-400">
        <span className="flex gap-1.5" aria-hidden>
          <span className="size-2.5 rounded-full bg-slate-700" />
          <span className="size-2.5 rounded-full bg-slate-700" />
          <span className="size-2.5 rounded-full bg-slate-700" />
        </span>
        <span className="ml-1">{title}</span>
      </figcaption>
      <pre className="flex-1 overflow-x-auto p-4 font-mono text-[12.5px] leading-relaxed break-words whitespace-pre-wrap text-slate-200">
        <code>{code}</code>
      </pre>
    </figure>
  );
}
