import { useEffect, useState } from "react";
import { createFileRoute } from "@tanstack/react-router";
import type { ReactNode } from "react";
import {
  Activity,
  AlertTriangle,
  BookOpen,
  CheckCircle2,
  Clock3,
  DoorClosed,
  DoorOpen,
  Droplets,
  Flame,
  Radio,
  RefreshCw,
  Shield,
  Signal,
  Snowflake,
  Users,
  Volume2,
  Wind,
  Wrench,
  XCircle,
  Zap,
} from "lucide-react";
import {
  advance,
  canSleep,
  createGame,
  isGameState,
  reduce,
  secretEligible,
} from "@/game/sim";
import { person } from "@/game/people";
import {
  ENDING_BODY,
  ENDING_TITLE,
  TEST_LABEL,
  TEST_ORDER,
} from "@/game/types";
import type { AskId, GameState, Intent, SysKey, TestKind } from "@/game/types";

export const Route = createFileRoute("/")({ component: Home });

const SAVE_KEY = "human-or-not-save-v1";
const ACTOR = "checkpoint-keeper";

const SYSTEMS: {
  key: SysKey;
  label: string;
  hint: string;
  icon: typeof Zap;
}[] = [
  { key: "power", label: "برق", hint: "ژنراتور و رادیو", icon: Zap },
  { key: "water", label: "آب", hint: "ذخیرهٔ آشامیدنی", icon: Droplets },
  { key: "heat", label: "دما", hint: "بخاری پناهگاه", icon: Flame },
  { key: "vent", label: "تهویه", hint: "گردش هوای داخل", icon: Wind },
];

const QUESTIONS: { id: AskId; label: string }[] = [
  { id: "name", label: "اسمت چیست؟" },
  { id: "from", label: "از کدام جاده آمدی؟" },
  { id: "why", label: "چرا تنهایی؟" },
  { id: "prove", label: "ثابت کن انسانی." },
];

const TEST_HINTS: Record<TestKind, string> = {
  teeth: "بررسی دندان‌ها",
  steam: "مشاهدهٔ بخار دهان",
  breath: "الگوی تنفس",
  death: "بررسی علائم حیاتی",
  archive: "بررسی مدارک",
  blood: "آزمایش نمونه",
};

function clockLabel(time: number) {
  const total = 6 * 60 + Math.floor(time);
  const hours = Math.floor(total / 60) % 24;
  const minutes = total % 60;
  return String(hours).padStart(2, "0") + ":" + String(minutes).padStart(2, "0");
}

function Panel({
  title,
  icon: Icon,
  detail,
  children,
}: {
  title: string;
  icon: typeof Activity;
  detail?: string;
  children: ReactNode;
}) {
  return (
    <section className="rounded-3xl border border-white/[0.08] bg-[#111a1b]/90 p-4 shadow-xl shadow-black/10 sm:p-5">
      <div className="mb-4 flex items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <Icon size={17} className="text-emerald-200" />
          <h2 className="text-sm font-bold text-zinc-100">{title}</h2>
        </div>
        {detail && <span className="text-[10px] text-zinc-500">{detail}</span>}
      </div>
      {children}
    </section>
  );
}

function Meter({
  label,
  value,
  hint,
  icon: Icon,
  onRepair,
  repaired,
}: {
  label: string;
  value: number;
  hint: string;
  icon: typeof Zap;
  onRepair: () => void;
  repaired: boolean;
}) {
  const barColor =
    value < 25 ? "bg-rose-400" : value < 50 ? "bg-amber-300" : "bg-emerald-300";
  const valueColor =
    value < 25 ? "text-rose-300" : value < 50 ? "text-amber-200" : "text-emerald-200";

  return (
    <div className="rounded-2xl border border-white/[0.07] bg-white/[0.025] p-3">
      <div className="flex items-center justify-between gap-2">
        <div className="flex min-w-0 items-center gap-2">
          <Icon size={16} className="shrink-0 text-emerald-200/80" />
          <div className="min-w-0">
            <p className="text-xs font-bold text-zinc-100">{label}</p>
            <p className="truncate text-[10px] text-zinc-500">{hint}</p>
          </div>
        </div>
        <span className={"font-mono text-sm font-bold tabular-nums " + valueColor}>
          {Math.round(value)}%
        </span>
      </div>
      <div className="mt-3 h-1.5 overflow-hidden rounded-full bg-white/[0.07]">
        <div
          className={"h-full rounded-full transition-all " + barColor}
          style={{ width: Math.max(0, Math.min(100, value)) + "%" }}
        />
      </div>
      <button
        type="button"
        onClick={onRepair}
        disabled={repaired}
        className="mt-3 w-full rounded-xl border border-emerald-200/15 bg-emerald-200/[0.06] px-2 py-2 text-[10px] font-bold text-emerald-100 transition hover:bg-emerald-200/[0.12] disabled:border-white/[0.05] disabled:bg-white/[0.02] disabled:text-zinc-600"
      >
        <span className="inline-flex items-center gap-1.5">
          <Wrench size={12} />
          {repaired ? "امروز تعمیر شده" : "تعمیر · افزایش ۴۸٪"}
        </span>
      </button>
    </div>
  );
}

function Stat({ label, value }: { label: string; value: number }) {
  return (
    <div className="rounded-2xl border border-white/[0.07] bg-white/[0.025] px-3 py-3 text-center">
      <p className="text-[10px] text-zinc-500">{label}</p>
      <p className="mt-1 font-mono text-xl font-black tabular-nums text-zinc-100">
        {value}
      </p>
    </div>
  );
}

function Home() {
  const [game, setGame] = useState<GameState>(() => createGame(1));
  const [ready, setReady] = useState(false);
  const [frequency, setFrequency] = useState(4.2);
  const [notice, setNotice] = useState("");
  const [reveals, setReveals] = useState<Record<string, string>>({});

  useEffect(() => {
    try {
      const saved = window.localStorage.getItem(SAVE_KEY);
      const parsed: unknown = saved ? JSON.parse(saved) : null;
      if (isGameState(parsed)) {
        setGame(parsed);
        setFrequency(parsed.freq);
      } else {
        setGame(createGame(Date.now()));
      }
    } catch {
      setGame(createGame(Date.now()));
    }
    setReady(true);
  }, []);

  useEffect(() => {
    if (!ready) return;
    try {
      window.localStorage.setItem(SAVE_KEY, JSON.stringify(game));
    } catch {
      setNotice("ذخیره‌سازی محلی در این مرورگر در دسترس نیست.");
    }
  }, [game, ready]);

  useEffect(() => {
    if (!ready || game.phase !== "day" || game.ending) return;
    const timer = window.setInterval(() => {
      setGame((current) => {
        if (current.phase !== "day" || current.ending) return current;
        const next = structuredClone(current);
        advance(next, 1, 1);
        return next;
      });
    }, 1000);
    return () => window.clearInterval(timer);
  }, [ready, game.phase, game.ending]);

  const perform = (intent: Intent) => {
    const next = structuredClone(game);
    const result = reduce(next, intent, ACTOR);
    setGame(next);
    if (result.toast) setNotice(result.toast);
    else if (result.structural) setNotice("");
    if (result.reveal) {
      const key = result.reveal.uid + ":" + result.reveal.test;
      setReveals((old) => ({ ...old, [key]: result.reveal!.text }));
    }
  };

  const startNewGame = () => {
    const next = createGame(Date.now());
    setGame(next);
    setFrequency(4.2);
    setNotice("نگهبانی تازه آغاز شد.");
    setReveals({});
  };

  const guest = game.atDoor ? person(game.atDoor.defId) : null;
  const guestUid = game.atDoor?.uid ?? "";
  const inspecting = Boolean(game.atDoor && game.inspecting && game.doorKeeper === ACTOR);
  const remaining = Math.max(
    0,
    game.plan[game.day - 1].guests.length - game.nextGuest,
  );
  const canTuneSecret = secretEligible(game);

  return (
    <main className="relative min-h-screen overflow-hidden bg-[#080e11] text-zinc-100">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_50%_0%,rgba(70,130,115,.14),transparent_55%)]" />
      <div className="pointer-events-none absolute -left-40 top-96 h-96 w-96 rounded-full bg-emerald-400/[0.035] blur-3xl" />
      <div className="pointer-events-none absolute -right-40 top-[35rem] h-96 w-96 rounded-full bg-cyan-400/[0.025] blur-3xl" />

      <div className="relative mx-auto max-w-[1440px] px-4 pb-10 pt-5 sm:px-6 lg:px-8">
        <header className="mb-5 flex flex-wrap items-center justify-between gap-4 border-b border-white/[0.08] pb-5">
          <div className="flex items-center gap-3">
            <div className="grid size-11 place-items-center rounded-2xl border border-emerald-200/20 bg-emerald-300/[0.08] text-emerald-200">
              <Snowflake size={22} />
            </div>
            <div>
              <p className="text-[10px] font-bold tracking-[0.3em] text-emerald-200/80">
                HUMAN OR NOT
              </p>
              <h1 className="mt-0.5 text-lg font-black sm:text-xl">دکهٔ کولاک</h1>
              <p className="text-[11px] text-zinc-500">
                ایستگاه ۰۷ · جادهٔ شمالی · آخرین پناهگاه
              </p>
            </div>
          </div>
          <div className="flex items-center gap-2">
            <div className="rounded-2xl border border-white/[0.08] bg-white/[0.035] px-3 py-2 text-center">
              <p className="text-[10px] text-zinc-500">روز نگهبانی</p>
              <p className="text-sm font-bold tabular-nums">
                {String(game.day).padStart(2, "0")} <span className="text-zinc-600">/ ۰۷</span>
              </p>
            </div>
            <div className="rounded-2xl border border-white/[0.08] bg-white/[0.035] px-3 py-2 text-center">
              <p className="text-[10px] text-zinc-500">زمان دکه</p>
              <p className="font-mono text-sm font-bold tabular-nums text-emerald-100">
                {clockLabel(game.time)}
              </p>
            </div>
            <button
              type="button"
              onClick={startNewGame}
              title="شروع بازی تازه"
              className="grid size-10 place-items-center rounded-xl border border-white/[0.08] bg-white/[0.035] text-zinc-400 transition hover:border-emerald-200/30 hover:text-emerald-100"
            >
              <RefreshCw size={16} />
            </button>
          </div>
        </header>

        {!ready && (
          <p className="mb-4 rounded-xl border border-white/[0.08] bg-white/[0.03] p-3 text-xs text-zinc-500">
            در حال بازیابی وضعیت نگهبانی…
          </p>
        )}

        {game.ending ? (
          <section className="mx-auto max-w-3xl rounded-[2rem] border border-emerald-100/15 bg-[#111a1b] p-7 text-center shadow-2xl shadow-black/30 sm:p-12">
            <div className="mx-auto mb-5 grid size-16 place-items-center rounded-2xl border border-emerald-200/20 bg-emerald-300/[0.08] text-emerald-200">
              <Shield size={30} />
            </div>
            <p className="text-xs font-bold tracking-[0.2em] text-emerald-200/75">
              پایان نگهبانی · روز {game.day}
            </p>
            <h2 className="mt-3 text-3xl font-black sm:text-4xl">
              {ENDING_TITLE[game.ending]}
            </h2>
            <p className="mx-auto mt-5 max-w-xl text-sm leading-9 text-zinc-300">
              {ENDING_BODY[game.ending]}
            </p>
            <div className="mt-8 grid grid-cols-2 gap-3 sm:grid-cols-4">
              <Stat label="پذیرفته‌شده" value={game.savedHumans + game.savedDoppels} />
              <Stat label="بازگشته" value={game.turnedHumans + game.turnedDoppels} />
              <Stat label="ساکنان باقی‌مانده" value={game.residents.length} />
              <Stat label="روزهای دوام" value={game.day} />
            </div>
            <button
              type="button"
              onClick={startNewGame}
              className="mt-8 rounded-xl bg-emerald-300 px-6 py-3 text-sm font-extrabold text-[#07120f] transition hover:bg-emerald-200"
            >
              نگهبانی دوباره
            </button>
          </section>
        ) : (
          <div className="grid gap-4 xl:grid-cols-[minmax(0,1fr)_360px]">
            <div className="min-w-0 space-y-4">
              <section className="relative overflow-hidden rounded-[2rem] border border-white/[0.09] bg-[#142021] p-6 shadow-2xl shadow-black/20 sm:min-h-[300px] sm:p-9">
                <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_70%_15%,rgba(130,170,155,.13),transparent_45%),linear-gradient(145deg,transparent,#080e11)]" />
                <div className="relative">
                  <div className="mb-8 inline-flex items-center gap-2 rounded-full border border-white/10 bg-black/20 px-3 py-1.5 text-[10px] font-semibold text-zinc-400">
                    <span className={"size-1.5 rounded-full " + (game.phase === "briefing" ? "bg-amber-300" : game.atDoor ? "bg-rose-300" : "bg-emerald-300")} />
                    {game.phase === "briefing" ? "گزارش صبحگاهی" : game.atDoor ? "مهمان پشت در" : "شیفت فعال"}
                  </div>

                  {game.phase === "briefing" ? (
                    <>
                      <p className="text-xs font-bold tracking-[0.2em] text-emerald-200/75">
                        گزارش شیفت · روز {game.day}
                      </p>
                      <h2 className="mt-3 text-3xl font-black sm:text-4xl">صبح بخیر، نگهبان.</h2>
                      <p className="mt-4 max-w-2xl text-sm leading-8 text-zinc-300">
                        {game.log[game.log.length - 1] ?? "کولاک شدت گرفته. پیش از شروع روز، تجهیزات را بررسی کن."}
                      </p>
                      <button
                        type="button"
                        disabled={!ready}
                        onClick={() => perform({ kind: "dismiss" })}
                        className="mt-6 rounded-xl bg-emerald-300 px-5 py-3 text-sm font-extrabold text-[#07120f] transition hover:bg-emerald-200 disabled:opacity-40"
                      >
                        شروع نگهبانی
                      </button>
                    </>
                  ) : inspecting && guest ? (
                    <>
                      <p className="text-xs font-bold tracking-[0.2em] text-amber-200/80">
                        مهمان در حال بررسی
                      </p>
                      <h2 className="mt-3 text-3xl font-black sm:text-4xl">{guest.name}</h2>
                      <p className="mt-3 max-w-xl text-sm leading-8 text-zinc-300">
                        مهمان را از کولاک به داخل راه داده‌ای تا بررسی‌اش کنی. پاسخ‌ها و نتیجهٔ آزمایش‌ها را کنار هم بگذار.
                      </p>
                      <span className="mt-4 inline-flex rounded-full border border-amber-200/15 bg-amber-200/[0.06] px-3 py-1.5 text-xs text-amber-100">
                        زمان انتظار متوقف شده
                      </span>
                    </>
                  ) : game.atDoor ? (
                    <>
                      <p className="text-xs font-bold tracking-[0.2em] text-rose-200/80">
                        ضربه روی در · مهمان منتظر است
                      </p>
                      <h2 className="mt-3 text-3xl font-black sm:text-4xl">کسی بیرون ایستاده.</h2>
                      <p className="mt-4 max-w-xl text-sm leading-8 text-zinc-300">
                        کولاک شدید است و مهمان مدت زیادی منتظر نمی‌ماند. برای بررسی، در را باز کن.
                      </p>
                      <div className="mt-6 flex flex-wrap items-center gap-3">
                        <button
                          type="button"
                          onClick={() => perform({ kind: "open-door" })}
                          className="inline-flex items-center gap-2 rounded-xl bg-emerald-300 px-5 py-3 text-sm font-extrabold text-[#07120f] transition hover:bg-emerald-200"
                        >
                          <DoorOpen size={16} /> باز کردن در
                        </button>
                        <span className="text-xs text-rose-200/80">
                          {Math.max(0, Math.ceil(game.atDoor.wait))} ثانیه تا بازگشت مهمان
                        </span>
                      </div>
                    </>
                  ) : (
                    <>
                      <p className="text-xs font-bold tracking-[0.2em] text-emerald-200/75">
                        اتاقک نگهبانی · شیفت فعال
                      </p>
                      <h2 className="mt-3 text-3xl font-black sm:text-4xl">جاده فعلاً ساکت است.</h2>
                      <p className="mt-4 max-w-xl text-sm leading-8 text-zinc-300">
                        به صدای ضربه‌ها گوش کن. تجهیزات را تعمیر کن، رادیو را بررسی کن و برای مهمان بعدی آماده بمان.
                      </p>
                      <div className="mt-6 flex flex-wrap gap-2">
                        <span className="rounded-xl border border-white/10 bg-black/20 px-3 py-2 text-xs text-zinc-400">
                          {remaining} مهمان در صف
                        </span>
                        <span className="rounded-xl border border-white/10 bg-black/20 px-3 py-2 text-xs text-zinc-400">
                          {game.residents.length} نفر در پناهگاه
                        </span>
                      </div>
                    </>
                  )}
                </div>
                <div className="pointer-events-none absolute bottom-0 left-0 right-0 h-20 bg-gradient-to-t from-[#080e11]/70 to-transparent" />
                <div className="pointer-events-none absolute bottom-8 left-8 hidden h-40 w-28 rounded-t-lg border-[6px] border-[#34423f] bg-[#0b1114] shadow-[0_0_45px_rgba(0,0,0,.4)] sm:block">
                  <div className="absolute inset-2 border border-white/[0.06] bg-gradient-to-b from-[#1c2928] to-[#0d1518]" />
                  <div className="absolute inset-x-4 top-5 h-12 border border-emerald-100/10 bg-[#071114]" />
                  <div className="absolute bottom-7 right-3 h-8 w-1 rounded-full bg-amber-200/60 shadow-[0_0_12px_rgba(253,230,138,.4)]" />
                </div>
              </section>

              {notice && (
                <div className="flex items-start gap-3 rounded-2xl border border-emerald-200/15 bg-emerald-200/[0.055] px-4 py-3 text-sm leading-7 text-emerald-50/90">
                  <Activity size={16} className="mt-1 shrink-0 text-emerald-200" />
                  <p className="min-w-0 flex-1">{notice}</p>
                  <button type="button" onClick={() => setNotice("")} aria-label="بستن پیام">
                    <XCircle size={16} className="text-emerald-100/50" />
                  </button>
                </div>
              )}

              {inspecting && guest && game.atDoor && (
                <Panel title="بررسی مهمان" icon={Shield} detail="تصمیم با توست">
                  <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
                    <div>
                      <p className="text-lg font-black">{guest.name}</p>
                      <p className="mt-1 text-[10px] text-zinc-500">شناسه: {game.atDoor.uid}</p>
                    </div>
                    <button
                      type="button"
                      onClick={() => perform({ kind: "release-door" })}
                      className="inline-flex items-center gap-2 rounded-lg border border-white/10 px-3 py-2 text-xs text-zinc-400 transition hover:bg-white/[0.05] hover:text-white"
                    >
                      <DoorClosed size={14} /> بستن در
                    </button>
                  </div>

                  <div>
                    <p className="mb-2 text-xs font-bold text-zinc-300">پرسش‌ها</p>
                    <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
                      {QUESTIONS.map((question) => (
                        <button
                          key={question.id}
                          type="button"
                          onClick={() => perform({ kind: "ask", q: question.id })}
                          className="rounded-xl border border-white/[0.08] bg-white/[0.025] px-3 py-3 text-xs font-semibold text-zinc-100 transition hover:border-emerald-200/25 hover:bg-emerald-200/[0.05]"
                        >
                          {question.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="mt-5">
                    <p className="mb-2 text-xs font-bold text-zinc-300">آزمایش‌ها</p>
                    <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
                      {TEST_ORDER.map((kind) => {
                        const used = game.tested.includes(game.atDoor!.uid + ":" + kind);
                        const key = guestUid + ":" + kind;
                        return (
                          <div key={kind} className="rounded-xl border border-white/[0.07] bg-white/[0.025] p-3">
                            <div className="flex items-center justify-between gap-2">
                              <p className="text-xs font-bold">{TEST_LABEL[kind]}</p>
                              <span className="font-mono text-[10px] text-zinc-500">×{game.kits[kind]}</span>
                            </div>
                            <p className="mt-1 min-h-8 text-[10px] leading-5 text-zinc-500">{TEST_HINTS[kind]}</p>
                            <button
                              type="button"
                              disabled={game.kits[kind] <= 0 && !used}
                              onClick={() => perform({ kind: "test", test: kind })}
                              className="mt-2 w-full rounded-lg border border-emerald-200/15 bg-emerald-200/[0.06] px-2 py-2 text-[10px] font-bold text-emerald-100 transition hover:bg-emerald-200/[0.12] disabled:border-white/[0.05] disabled:bg-white/[0.02] disabled:text-zinc-600"
                            >
                              {used ? "بررسی دوباره" : "انجام آزمایش"}
                            </button>
                            {reveals[key] && (
                              <p className="mt-2 rounded-lg border border-amber-100/10 bg-amber-100/[0.045] p-2 text-[10px] leading-6 text-amber-50/85">
                                {reveals[key]}
                              </p>
                            )}
                          </div>
                        );
                      })}
                    </div>
                  </div>

                  <div className="mt-5 grid gap-2 sm:grid-cols-2">
                    <button
                      type="button"
                      onClick={() => perform({ kind: "admit" })}
                      className="inline-flex items-center justify-center gap-2 rounded-xl bg-emerald-300 px-4 py-3 text-sm font-extrabold text-[#07120f] transition hover:bg-emerald-200"
                    >
                      <CheckCircle2 size={16} /> پذیرش در پناهگاه
                    </button>
                    <button
                      type="button"
                      onClick={() => perform({ kind: "reject" })}
                      className="inline-flex items-center justify-center gap-2 rounded-xl border border-rose-300/20 bg-rose-300/[0.07] px-4 py-3 text-sm font-bold text-rose-100 transition hover:bg-rose-300/[0.13]"
                    >
                      <XCircle size={16} /> رد درخواست ورود
                    </button>
                  </div>

                  {game.transcript.length > 0 && (
                    <div className="mt-5 border-t border-white/[0.07] pt-4">
                      <p className="mb-2 text-xs font-bold text-zinc-300">رونوشت مکالمه</p>
                      <div className="max-h-44 space-y-2 overflow-y-auto">
                        {game.transcript.slice(-8).map((line, index) => (
                          <p key={index} className="text-xs leading-6 text-zinc-400">
                            <span className="font-bold text-emerald-200">{line.who}: </span>
                            {line.text}
                          </p>
                        ))}
                      </div>
                    </div>
                  )}
                </Panel>
              )}

              <div className="grid gap-4 lg:grid-cols-2">
                <Panel title="ساکنان پناهگاه" icon={Users} detail={game.residents.length + " نفر"}>
                  {game.residents.length === 0 ? (
                    <div className="rounded-xl border border-dashed border-white/10 px-4 py-8 text-center">
                      <Users size={22} className="mx-auto mb-2 text-zinc-600" />
                      <p className="text-xs text-zinc-500">هنوز کسی را به پناهگاه نپذیرفته‌ای.</p>
                    </div>
                  ) : (
                    <div className="space-y-2">
                      {game.residents.map((resident) => (
                        <div key={resident.uid} className="flex items-center gap-3 rounded-xl border border-white/[0.06] bg-white/[0.025] p-3">
                          <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-emerald-200/[0.07] text-emerald-100">
                            <Users size={17} />
                          </div>
                          <div className="min-w-0 flex-1">
                            <p className="truncate text-xs font-bold">{resident.name}</p>
                            <p className="mt-1 text-[10px] text-zinc-500">تشنگی {resident.thirst}/۲</p>
                          </div>
                          <button
                            type="button"
                            onClick={() => perform({ kind: "talk", uid: resident.uid })}
                            className="rounded-lg border border-white/10 px-2.5 py-2 text-[10px] text-zinc-300 transition hover:border-emerald-200/20 hover:text-emerald-100"
                          >
                            گفت‌وگو
                          </button>
                          <button
                            type="button"
                            onClick={() => perform({ kind: "purge", uid: resident.uid })}
                            className="rounded-lg border border-rose-200/10 px-2.5 py-2 text-[10px] text-rose-200/75 transition hover:bg-rose-300/[0.08]"
                          >
                            اخراج
                          </button>
                        </div>
                      ))}
                    </div>
                  )}
                  {game.transcript.length > 0 && !inspecting && (
                    <p className="mt-3 rounded-xl border border-emerald-200/10 bg-emerald-200/[0.035] p-3 text-xs leading-6 text-emerald-50/80">
                      <span className="font-bold text-emerald-200">{game.transcript[game.transcript.length - 1].who}: </span>
                      {game.transcript[game.transcript.length - 1].text}
                    </p>
                  )}
                </Panel>

                <Panel title="رادیوی موج کوتاه" icon={Radio} detail="MHz">
                  <div className="rounded-xl border border-white/[0.07] bg-black/20 p-4">
                    <div className="flex items-center justify-between text-[10px] text-zinc-500">
                      <span>۳.۰۰</span>
                      <span className="font-mono text-base font-bold text-emerald-100">{frequency.toFixed(2)}</span>
                      <span>۸.۰۰</span>
                    </div>
                    <input
                      type="range"
                      min="3"
                      max="8"
                      step="0.01"
                      value={frequency}
                      onChange={(event) => setFrequency(Number(event.target.value))}
                      className="mt-4 w-full accent-emerald-300"
                      aria-label="تنظیم فرکانس رادیو"
                    />
                    <div className="mt-3 flex flex-wrap gap-2">
                      <button type="button" onClick={() => setFrequency(4.2)} className="rounded-lg border border-white/10 px-3 py-2 text-[10px] text-zinc-300 hover:bg-white/[0.06]">کانال ۴.۲۰</button>
                      <button type="button" onClick={() => setFrequency(4.77)} className="rounded-lg border border-white/10 px-3 py-2 text-[10px] text-zinc-300 hover:bg-white/[0.06]">خط سفید ۴.۷۷</button>
                      <button type="button" onClick={() => setFrequency(7.77)} className="rounded-lg border border-white/10 px-3 py-2 text-[10px] text-zinc-300 hover:bg-white/[0.06]">خط قدیم ۷.۷۷</button>
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => perform({ kind: "listen", freq: frequency })}
                    className="mt-3 flex w-full items-center justify-center gap-2 rounded-xl border border-cyan-200/15 bg-cyan-200/[0.06] px-4 py-3 text-sm font-bold text-cyan-100 transition hover:bg-cyan-200/[0.12]"
                  >
                    <Volume2 size={16} /> گوش دادن به موج
                  </button>
                  {game.secretTuned && (
                    <p className="mt-3 flex items-center gap-2 rounded-xl border border-emerald-200/15 bg-emerald-200/[0.055] px-3 py-2 text-xs text-emerald-100">
                      <Signal size={14} /> فرکانس سفید ثبت شده است.
                    </p>
                  )}
                  {canTuneSecret && (
                    <button
                      type="button"
                      onClick={() => perform({ kind: "secret" })}
                      className="mt-3 w-full rounded-xl bg-emerald-300 px-4 py-3 text-sm font-extrabold text-[#07120f] transition hover:bg-emerald-200"
                    >
                      باز کردن مسیر مخفی
                    </button>
                  )}
                </Panel>
              </div>

              <Panel title="پایان روز" icon={Clock3} detail="پس از رسیدگی به مهمان‌ها">
                <div className="grid gap-3 sm:grid-cols-3">
                  <Stat label="پذیرفته‌شده" value={game.savedHumans + game.savedDoppels} />
                  <Stat label="بازگشته" value={game.turnedHumans + game.turnedDoppels} />
                  <Stat label="مهمان باقی‌مانده" value={remaining + (game.atDoor ? 1 : 0)} />
                </div>
                <div className="mt-4 flex flex-wrap gap-2">
                  {canSleep(game) && (
                    <button
                      type="button"
                      onClick={() => perform({ kind: "sleep" })}
                      className="rounded-xl bg-emerald-300 px-4 py-3 text-xs font-extrabold text-[#07120f] transition hover:bg-emerald-200"
                    >
                      گذراندن شب
                    </button>
                  )}
                  {game.day >= 7 && game.phase === "day" && (
                    <button
                      type="button"
                      onClick={() => perform({ kind: "signal" })}
                      className="inline-flex items-center gap-2 rounded-xl border border-amber-200/20 bg-amber-200/[0.07] px-4 py-3 text-xs font-bold text-amber-100 transition hover:bg-amber-200/[0.12]"
                    >
                      <Signal size={14} /> ارسال علامت نجات
                    </button>
                  )}
                </div>
                {game.phase === "day" && !canSleep(game) && (
                  <p className="mt-3 text-[10px] leading-6 text-zinc-500">
                    برای گذراندن شب باید همهٔ مهمان‌های برنامهٔ امروز تعیین تکلیف شده باشند و کسی پشت در نمانده باشد.
                  </p>
                )}
              </Panel>
            </div>

            <aside className="min-w-0 space-y-4">
              <Panel title="سلامت تجهیزات" icon={Activity} detail="وضعیت فعلی">
                <div className="grid grid-cols-2 gap-2">
                  {SYSTEMS.map((system) => (
                    <Meter
                      key={system.key}
                      label={system.label}
                      value={game.systems[system.key]}
                      hint={system.hint}
                      icon={system.icon}
                      repaired={game.repairs[system.key] <= 0}
                      onRepair={() => perform({ kind: "repair", sys: system.key })}
                    />
                  ))}
                </div>
              </Panel>

              <Panel title="موجودی کیت‌ها" icon={Shield} detail="مصرف باقی‌مانده">
                <div className="grid grid-cols-3 gap-2">
                  {TEST_ORDER.map((kind) => (
                    <div key={kind} className="rounded-xl border border-white/[0.06] bg-white/[0.025] px-2 py-3 text-center">
                      <p className="text-[10px] text-zinc-500">{TEST_LABEL[kind]}</p>
                      <p className="mt-1 font-mono text-lg font-bold tabular-nums">{game.kits[kind]}</p>
                    </div>
                  ))}
                </div>
                <p className="mt-3 text-[10px] leading-5 text-zinc-500">
                  هر کیت محدود است. آزمایش تکراری روی یک مهمان دوباره مصرف ندارد.
                </p>
              </Panel>

              <Panel title="گزارش نگهبانی" icon={BookOpen} detail={game.log.length + " رویداد"}>
                <div className="max-h-80 space-y-2 overflow-y-auto">
                  {[...game.log].slice(-12).reverse().map((line, index) => (
                    <div key={index} className="flex gap-2 rounded-xl border border-white/[0.045] bg-black/15 px-3 py-2.5">
                      <span className="mt-1 size-1.5 shrink-0 rounded-full bg-emerald-200/60" />
                      <p className="text-[10px] leading-6 text-zinc-400">{line}</p>
                    </div>
                  ))}
                </div>
              </Panel>

              <div className="rounded-2xl border border-amber-100/10 bg-amber-100/[0.035] p-4">
                <div className="flex items-start gap-2.5">
                  <AlertTriangle size={16} className="mt-0.5 shrink-0 text-amber-200/80" />
                  <div>
                    <p className="text-xs font-bold text-amber-100/90">یادآوری شیفت</p>
                    <p className="mt-1 text-[10px] leading-6 text-zinc-400">
                      وضعیت برق، آب، گرما و تهویه را پیش از پایان روز بررسی کن. ذخیرهٔ بازی روی همین دستگاه انجام می‌شود.
                    </p>
                  </div>
                </div>
              </div>
            </aside>
          </div>
        )}

        <footer className="mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-white/[0.07] pt-4 text-[10px] text-zinc-600">
          <span>HUMAN OR NOT · THE LAST CHECKPOINT</span>
          <span className="inline-flex items-center gap-1.5">
            <Shield size={12} /> ذخیرهٔ خودکار روی همین دستگاه
          </span>
        </footer>
      </div>
    </main>
  );
}
