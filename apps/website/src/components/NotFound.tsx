import { Link } from "@tanstack/react-router";
import { ArrowRight } from "lucide-react";

export function NotFound() {
  return (
    <section className="section flex min-h-[60vh] flex-col items-center justify-center py-24 text-center">
      <p className="eyebrow">404</p>
      <h1 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">
        This page is not here.
      </h1>
      <p className="mt-4 max-w-md text-slate-600 dark:text-slate-400">
        The address may be mistyped, or the page has moved.
      </p>
      <Link to="/" className="button-primary mt-8">
        Go to the home page
        <ArrowRight className="size-4" aria-hidden />
      </Link>
    </section>
  );
}
