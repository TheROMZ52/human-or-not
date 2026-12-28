import { createFileRoute } from "@tanstack/react-router";

export const Route = createFileRoute("/")({ component: Home });

function Home() {
  return (
    <main className="mx-auto flex min-h-screen max-w-3xl flex-col items-center justify-center gap-5 px-6 py-16 text-center">
      <p className="text-sm font-semibold tracking-[0.3em] text-emerald-400">
        HUMAN OR NOT
      </p>
      <h1 className="text-4xl font-bold sm:text-6xl">The last checkpoint</h1>
      <p className="max-w-xl text-base leading-8 text-zinc-300">
        The application shell is online. The game interface is not connected
        to this route yet.
      </p>
    </main>
  );
}
