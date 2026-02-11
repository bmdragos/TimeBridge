import { useState, useMemo, useCallback, useRef, useEffect } from "react";

const TIMEZONES = [
  { label: "Honolulu (HST)", value: "Pacific/Honolulu", offset: -10 },
  { label: "Anchorage (AKST)", value: "America/Anchorage", offset: -9 },
  { label: "Los Angeles (PST)", value: "America/Los_Angeles", offset: -8 },
  { label: "Denver (MST)", value: "America/Denver", offset: -7 },
  { label: "Salt Lake City (MST)", value: "America/Denver", offset: -7 },
  { label: "Phoenix (MST)", value: "America/Phoenix", offset: -7 },
  { label: "Chicago (CST)", value: "America/Chicago", offset: -6 },
  { label: "Minneapolis (CST)", value: "America/Chicago", offset: -6 },
  { label: "New York (EST)", value: "America/New_York", offset: -5 },
  { label: "São Paulo (BRT)", value: "America/Sao_Paulo", offset: -3 },
  { label: "London (GMT)", value: "Europe/London", offset: 0 },
  { label: "Warsaw (CET)", value: "Europe/Warsaw", offset: 1 },
  { label: "Sofia (EET)", value: "Europe/Sofia", offset: 2 },
  { label: "Cairo / Alexandria (EET)", value: "Africa/Cairo", offset: 2 },
  { label: "Johannesburg (SAST)", value: "Africa/Johannesburg", offset: 2 },
  { label: "Istanbul (TRT)", value: "Europe/Istanbul", offset: 3 },
  { label: "Dubai (GST)", value: "Asia/Dubai", offset: 4 },
  { label: "Mumbai (IST)", value: "Asia/Kolkata", offset: 5.5 },
  { label: "Bangkok (ICT)", value: "Asia/Bangkok", offset: 7 },
  { label: "Hong Kong (HKT)", value: "Asia/Hong_Kong", offset: 8 },
  { label: "Singapore (SGT)", value: "Asia/Singapore", offset: 8 },
  { label: "Tokyo (JST)", value: "Asia/Tokyo", offset: 9 },
  { label: "Adelaide (ACDT)", value: "Australia/Adelaide", offset: 10.5 },
  { label: "Sydney (AEDT)", value: "Australia/Sydney", offset: 11 },
  { label: "Auckland (NZDT)", value: "Pacific/Auckland", offset: 13 },
];

function formatTime(date, timezone) {
  try {
    return new Intl.DateTimeFormat("en-US", {
      timeZone: timezone,
      hour: "numeric",
      minute: "2-digit",
      second: "2-digit",
      hour12: true,
    }).format(date);
  } catch {
    return "—";
  }
}

function formatDate(date, timezone) {
  try {
    return new Intl.DateTimeFormat("en-US", {
      timeZone: timezone,
      weekday: "short",
      month: "short",
      day: "numeric",
    }).format(date);
  } catch {
    return "—";
  }
}

function getHour24(date, timezone) {
  try {
    const h = new Intl.DateTimeFormat("en-US", {
      timeZone: timezone,
      hour: "numeric",
      hour12: false,
    }).format(date);
    return parseInt(h, 10);
  } catch {
    return 12;
  }
}

function getDayContext(date, timezone) {
  const hour = getHour24(date, timezone);
  if (hour >= 6 && hour < 12) return { label: "morning", color: "#f59e0b", bg: "rgba(245,158,11,0.08)" };
  if (hour >= 12 && hour < 17) return { label: "afternoon", color: "#3b82f6", bg: "rgba(59,130,246,0.08)" };
  if (hour >= 17 && hour < 21) return { label: "evening", color: "#8b5cf6", bg: "rgba(139,92,246,0.08)" };
  return { label: "night", color: "#64748b", bg: "rgba(100,116,139,0.08)" };
}

function getOffsetDiff(date, tz1, tz2) {
  try {
    const fmt = (tz) => {
      const parts = new Intl.DateTimeFormat("en-US", {
        timeZone: tz,
        year: "numeric", month: "2-digit", day: "2-digit",
        hour: "2-digit", minute: "2-digit", hour12: false,
      }).formatToParts(date);
      const get = (t) => parts.find(p => p.type === t)?.value;
      return new Date(`${get("year")}-${get("month")}-${get("day")}T${get("hour")}:${get("minute")}:00`);
    };
    const diff = (fmt(tz2) - fmt(tz1)) / (1000 * 60 * 60);
    const sign = diff >= 0 ? "+" : "";
    const abs = Math.abs(diff);
    const h = Math.floor(abs);
    const m = Math.round((abs - h) * 60);
    return `${sign}${diff >= 0 ? "" : "-"}${h}${m > 0 ? `:${String(m).padStart(2, "0")}` : ""}h`;
  } catch {
    return "—";
  }
}

function getDayDiff(date, tz1, tz2) {
  try {
    const d1 = new Intl.DateTimeFormat("en-US", { timeZone: tz1, day: "numeric" }).format(date);
    const d2 = new Intl.DateTimeFormat("en-US", { timeZone: tz2, day: "numeric" }).format(date);
    if (d1 === d2) return null;
    const n1 = parseInt(d1); const n2 = parseInt(d2);
    if (n2 > n1 || (n1 > 25 && n2 < 5)) return "+1 day";
    if (n2 < n1 || (n2 > 25 && n1 < 5)) return "-1 day";
    return null;
  } catch { return null; }
}

function ClockFace({ date, timezone, label, isTarget }) {
  const ctx = getDayContext(date, timezone);
  const timeStr = formatTime(date, timezone);
  const dateStr = formatDate(date, timezone);
  const hour = getHour24(date, timezone);
  const icon = (hour >= 6 && hour < 18) ? "☀️" : "🌙";

  return (
    <div style={{
      flex: 1,
      minWidth: 200,
      padding: "20px 16px",
      borderRadius: 12,
      background: ctx.bg,
      border: `1px solid ${isTarget ? ctx.color : "rgba(255,255,255,0.06)"}`,
      transition: "all 0.2s ease",
      position: "relative",
    }}>
      <div style={{ position: "absolute", top: 12, right: 14, fontSize: 20, opacity: 0.7 }}>{icon}</div>
      <div style={{ fontSize: 11, fontWeight: 600, textTransform: "uppercase", letterSpacing: "0.08em", color: "rgba(255,255,255,0.4)", marginBottom: 4 }}>
        {isTarget ? "Target" : "You"}
      </div>
      <div style={{ fontSize: 14, fontWeight: 500, color: "rgba(255,255,255,0.7)", marginBottom: 8 }}>
        {label}
      </div>
      <div style={{ fontSize: 36, fontWeight: 300, fontVariantNumeric: "tabular-nums", color: "#fff", lineHeight: 1.1 }}>
        {timeStr}
      </div>
      <div style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 8 }}>
        <span style={{ fontSize: 13, color: "rgba(255,255,255,0.5)" }}>{dateStr}</span>
        <span style={{
          fontSize: 11, fontWeight: 500, color: ctx.color,
          padding: "2px 8px", borderRadius: 99,
          background: `${ctx.color}18`,
        }}>
          {ctx.label}
        </span>
      </div>
    </div>
  );
}

function Scrubber({ offsetMinutes, onChange }) {
  const trackRef = useRef(null);
  const dragging = useRef(false);

  const maxMinutes = 24 * 60;
  const pct = ((offsetMinutes + maxMinutes) / (2 * maxMinutes)) * 100;

  const handleMove = useCallback((clientX) => {
    if (!trackRef.current) return;
    const rect = trackRef.current.getBoundingClientRect();
    const raw = (clientX - rect.left) / rect.width;
    const clamped = Math.max(0, Math.min(1, raw));
    const rawOffset = clamped * 2 * maxMinutes - maxMinutes;
    // Snap to clock-aligned 15-min boundaries
    const nowMs = Date.now();
    const nowMins = new Date(nowMs).getMinutes();
    const minsIntoSlot = nowMins % 15;
    // Round to nearest 15-min clock mark by accounting for current minute position
    const aligned = Math.round((rawOffset + minsIntoSlot) / 15) * 15 - minsIntoSlot;
    const clamped2 = Math.max(-maxMinutes, Math.min(maxMinutes, aligned));
    onChange(clamped2);
  }, [onChange, maxMinutes]);

  const onPointerDown = useCallback((e) => {
    dragging.current = true;
    e.target.setPointerCapture(e.pointerId);
    handleMove(e.clientX);
  }, [handleMove]);

  const onPointerMove = useCallback((e) => {
    if (dragging.current) handleMove(e.clientX);
  }, [handleMove]);

  const onPointerUp = useCallback(() => {
    dragging.current = false;
  }, []);

  const hours = Math.floor(Math.abs(offsetMinutes) / 60);
  const mins = Math.abs(offsetMinutes) % 60;
  const sign = offsetMinutes >= 0 ? "+" : "-";
  const label = offsetMinutes === 0
    ? "now"
    : `${sign}${hours}h${mins > 0 ? ` ${mins}m` : ""}`;

  return (
    <div style={{ padding: "0 4px" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", marginBottom: 8 }}>
        <span style={{ fontSize: 12, color: "rgba(255,255,255,0.4)", fontWeight: 500 }}>Scrub time</span>
        <span style={{ fontSize: 14, fontWeight: 600, fontVariantNumeric: "tabular-nums", color: offsetMinutes === 0 ? "rgba(255,255,255,0.4)" : "#3b82f6" }}>
          {label}
        </span>
      </div>
      <div
        ref={trackRef}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        style={{
          position: "relative",
          height: 40,
          cursor: "pointer",
          touchAction: "none",
          userSelect: "none",
        }}
      >
        {/* tick marks */}
        <div style={{ position: "absolute", top: 12, left: 0, right: 0, height: 16, display: "flex", justifyContent: "space-between", padding: "0 1px" }}>
          {Array.from({ length: 49 }, (_, i) => (
            <div key={i} style={{
              width: 1,
              height: i % 4 === 0 ? 14 : i % 2 === 0 ? 8 : 4,
              background: i === 24 ? "rgba(255,255,255,0.3)" : "rgba(255,255,255,0.08)",
              alignSelf: "center",
            }} />
          ))}
        </div>
        {/* track */}
        <div style={{
          position: "absolute", top: "50%", left: 0, right: 0,
          height: 3, borderRadius: 2,
          background: "rgba(255,255,255,0.08)",
          transform: "translateY(-50%)",
        }} />
        {/* active region */}
        <div style={{
          position: "absolute", top: "50%",
          left: offsetMinutes >= 0 ? "50%" : `${pct}%`,
          width: offsetMinutes >= 0 ? `${pct - 50}%` : `${50 - pct}%`,
          height: 3, borderRadius: 2,
          background: "#3b82f6",
          transform: "translateY(-50%)",
          transition: dragging.current ? "none" : "left 0.05s, width 0.05s",
        }} />
        {/* thumb */}
        <div style={{
          position: "absolute",
          left: `${pct}%`,
          top: "50%",
          transform: "translate(-50%, -50%)",
          width: 20, height: 20,
          borderRadius: 10,
          background: "#3b82f6",
          boxShadow: "0 0 12px rgba(59,130,246,0.4)",
          transition: dragging.current ? "none" : "left 0.05s",
        }} />
      </div>
      <div style={{ display: "flex", justifyContent: "space-between", marginTop: 2 }}>
        <span style={{ fontSize: 10, color: "rgba(255,255,255,0.25)" }}>-24h</span>
        <span style={{ fontSize: 10, color: "rgba(255,255,255,0.25)" }}>now</span>
        <span style={{ fontSize: 10, color: "rgba(255,255,255,0.25)" }}>+24h</span>
      </div>
    </div>
  );
}

function QuickOffsets({ onChange }) {
  const presets = [
    { label: "-6h", mins: -360 },
    { label: "-3h", mins: -180 },
    { label: "-1h", mins: -60 },
    { label: "Now", mins: 0 },
    { label: "+1h", mins: 60 },
    { label: "+3h", mins: 180 },
    { label: "+6h", mins: 360 },
  ];
  return (
    <div style={{ display: "flex", gap: 6, justifyContent: "center", flexWrap: "wrap" }}>
      {presets.map(p => (
        <button
          key={p.label}
          onClick={() => onChange(p.mins)}
          style={{
            padding: "5px 12px", borderRadius: 6,
            border: "1px solid rgba(255,255,255,0.08)",
            background: p.mins === 0 ? "rgba(255,255,255,0.06)" : "transparent",
            color: "rgba(255,255,255,0.5)",
            fontSize: 12, fontWeight: 500, cursor: "pointer",
            transition: "all 0.15s",
          }}
          onMouseEnter={e => { e.target.style.background = "rgba(255,255,255,0.08)"; e.target.style.color = "#fff"; }}
          onMouseLeave={e => { e.target.style.background = p.mins === 0 ? "rgba(255,255,255,0.06)" : "transparent"; e.target.style.color = "rgba(255,255,255,0.5)"; }}
        >
          {p.label}
        </button>
      ))}
    </div>
  );
}

export default function TimezoneScrubber() {
  const [myTz, setMyTz] = useState("America/Chicago");
  const [targetTz, setTargetTz] = useState("Australia/Adelaide");
  const [offsetMinutes, setOffsetMinutes] = useState(0);
  const [now, setNow] = useState(Date.now());

  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, []);

  const simulated = useMemo(() => new Date(now + offsetMinutes * 60 * 1000), [now, offsetMinutes]);

  const myLabel = TIMEZONES.find(t => t.value === myTz)?.label || myTz;
  const targetLabel = TIMEZONES.find(t => t.value === targetTz)?.label || targetTz;
  const offsetLabel = getOffsetDiff(simulated, myTz, targetTz);
  const dayDiff = getDayDiff(simulated, myTz, targetTz);

  return (
    <div style={{
      minHeight: "100vh",
      background: "#0a0a0f",
      color: "#fff",
      fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
      padding: "24px 16px",
      maxWidth: 520,
      margin: "0 auto",
    }}>
      <div style={{ marginBottom: 24 }}>
        <h1 style={{ fontSize: 18, fontWeight: 600, margin: 0, marginBottom: 4 }}>Time Bridge</h1>
        <p style={{ fontSize: 13, color: "rgba(255,255,255,0.35)", margin: 0 }}>
          Scrub to simulate any time — both clocks stay linked
        </p>
      </div>

      {/* Timezone selectors */}
      <div style={{ display: "flex", gap: 10, marginBottom: 16 }}>
        {[
          { label: "Your timezone", value: myTz, setter: setMyTz },
          { label: "Target timezone", value: targetTz, setter: setTargetTz },
        ].map(({ label, value, setter }) => (
          <div key={label} style={{ flex: 1 }}>
            <div style={{ fontSize: 11, fontWeight: 500, color: "rgba(255,255,255,0.35)", marginBottom: 4, textTransform: "uppercase", letterSpacing: "0.06em" }}>
              {label}
            </div>
            <select
              value={value}
              onChange={e => setter(e.target.value)}
              style={{
                width: "100%", padding: "8px 10px",
                borderRadius: 8, border: "1px solid rgba(255,255,255,0.1)",
                background: "rgba(255,255,255,0.04)", color: "#fff",
                fontSize: 13, cursor: "pointer",
                appearance: "none",
                WebkitAppearance: "none",
                backgroundImage: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12' viewBox='0 0 12 12'%3E%3Cpath d='M3 5l3 3 3-3' fill='none' stroke='%23666' stroke-width='1.5'/%3E%3C/svg%3E")`,
                backgroundRepeat: "no-repeat",
                backgroundPosition: "right 10px center",
                paddingRight: 28,
              }}
            >
              {TIMEZONES.map(tz => (
                <option key={tz.value + tz.label} value={tz.value} style={{ background: "#1a1a2e", color: "#fff" }}>
                  {tz.label}
                </option>
              ))}
            </select>
          </div>
        ))}
      </div>

      {/* Offset badge */}
      <div style={{ textAlign: "center", marginBottom: 16 }}>
        <span style={{
          display: "inline-flex", alignItems: "center", gap: 6,
          padding: "4px 14px", borderRadius: 99,
          background: "rgba(255,255,255,0.04)",
          border: "1px solid rgba(255,255,255,0.06)",
          fontSize: 13, color: "rgba(255,255,255,0.5)",
        }}>
          <span>Offset: <strong style={{ color: "#fff" }}>{offsetLabel}</strong></span>
          {dayDiff && <span style={{ color: "#f59e0b", fontWeight: 600, fontSize: 11 }}>{dayDiff}</span>}
        </span>
      </div>

      {/* Clocks */}
      <div style={{ display: "flex", gap: 10, marginBottom: 24 }}>
        <ClockFace date={simulated} timezone={myTz} label={myLabel} isTarget={false} />
        <ClockFace date={simulated} timezone={targetTz} label={targetLabel} isTarget={true} />
      </div>

      {/* Scrubber */}
      <div style={{
        background: "rgba(255,255,255,0.02)",
        border: "1px solid rgba(255,255,255,0.06)",
        borderRadius: 12,
        padding: "16px 14px",
        marginBottom: 16,
      }}>
        <Scrubber offsetMinutes={offsetMinutes} onChange={setOffsetMinutes} />
      </div>

      {/* Quick offsets */}
      <QuickOffsets onChange={setOffsetMinutes} />

      {/* Working hours hint */}
      <div style={{
        marginTop: 24,
        padding: "12px 14px",
        borderRadius: 10,
        background: "rgba(255,255,255,0.02)",
        border: "1px solid rgba(255,255,255,0.04)",
      }}>
        <div style={{ fontSize: 11, fontWeight: 600, color: "rgba(255,255,255,0.3)", textTransform: "uppercase", letterSpacing: "0.06em", marginBottom: 8 }}>
          Working hours overlap
        </div>
        <WorkingHoursBar myTz={myTz} targetTz={targetTz} simulated={simulated} />
      </div>
    </div>
  );
}

function WorkingHoursBar({ myTz, targetTz, simulated }) {
  // Get the offset between two timezones by comparing actual formatted hours
  const getOffsetHours = (tz1, tz2, date) => {
    try {
      // Create timestamps for known UTC times and compare what each tz reports
      const getComponents = (tz) => {
        const parts = new Intl.DateTimeFormat("en-US", {
          timeZone: tz,
          year: "numeric", month: "2-digit", day: "2-digit",
          hour: "2-digit", minute: "2-digit", hour12: false,
        }).formatToParts(date);
        const g = (t) => parseInt(parts.find(p => p.type === t)?.value || "0", 10);
        return { day: g("day"), hour: g("hour") === 24 ? 0 : g("hour"), minute: g("minute") };
      };
      const c1 = getComponents(tz1);
      const c2 = getComponents(tz2);
      let diffHours = (c2.hour - c1.hour) + (c2.minute - c1.minute) / 60;
      // Account for day boundary
      if (c2.day !== c1.day) {
        if (c2.day > c1.day || (c1.day > 25 && c2.day < 5)) diffHours += 24;
        else if (c2.day < c1.day || (c2.day > 25 && c1.day < 5)) diffHours -= 24;
      }
      return diffHours;
    } catch {
      return 0;
    }
  };

  const offsetH = getOffsetHours(myTz, targetTz, simulated);

  // Target's 8am-6pm mapped to MY timezone
  // If target is +14h ahead, their 8am = my 8-14 = my -6 = my 18 (6pm prev day)
  const theirStartInMyTz = ((8 - offsetH) % 24 + 24) % 24;
  const theirEndInMyTz = ((18 - offsetH) % 24 + 24) % 24;

  const myStart = 8, myEnd = 18;

  // Render a range on the 24h bar, handling wrap-around
  const RangeBar = ({ start, end, color, yPos, height }) => {
    const wraps = end <= start;
    if (wraps) {
      return (<>
        <div style={{
          position: "absolute", top: yPos, height,
          left: `${(start / 24) * 100}%`,
          width: `${((24 - start) / 24) * 100}%`,
          background: color,
        }} />
        <div style={{
          position: "absolute", top: yPos, height,
          left: 0,
          width: `${(end / 24) * 100}%`,
          background: color,
        }} />
      </>);
    }
    return (
      <div style={{
        position: "absolute", top: yPos, height,
        left: `${(start / 24) * 100}%`,
        width: `${((end - start) / 24) * 100}%`,
        background: color,
      }} />
    );
  };

  // Compute overlap hours between two ranges (handling wraps)
  const computeOverlap = (s1, e1, s2, e2) => {
    // Convert ranges to sets of hours covered, then intersect
    const inRange = (h, s, e) => {
      if (e > s) return h >= s && h < e;
      return h >= s || h < e; // wraps
    };
    let count = 0;
    // Check each half-hour slot
    for (let h = 0; h < 24; h += 0.5) {
      if (inRange(h, s1, e1) && inRange(h, s2, e2)) count += 0.5;
    }
    return count;
  };

  const overlapHours = computeOverlap(myStart, myEnd, theirStartInMyTz, theirEndInMyTz);

  // Compute overlap segments for rendering
  const getOverlapSegments = (s1, e1, s2, e2) => {
    const inRange = (h, s, e) => {
      if (e > s) return h >= s && h < e;
      return h >= s || h < e;
    };
    const segments = [];
    let segStart = null;
    for (let h = 0; h <= 24; h += 0.25) {
      const hMod = h % 24;
      const inBoth = inRange(hMod, s1, e1) && inRange(hMod, s2, e2);
      if (inBoth && segStart === null) segStart = h;
      if ((!inBoth || h === 24) && segStart !== null) {
        segments.push({ start: segStart, end: h });
        segStart = null;
      }
    }
    return segments;
  };

  const overlapSegments = getOverlapSegments(myStart, myEnd, theirStartInMyTz, theirEndInMyTz);

  const currentHour = getHour24(simulated, myTz) + new Date(simulated).getMinutes() / 60;

  // Hour labels
  const hourLabels = [0, 6, 12, 18, 24];

  return (
    <div>
      <div style={{ position: "relative", height: 36, borderRadius: 6, overflow: "hidden", background: "rgba(255,255,255,0.04)" }}>
        {/* Your working hours - top half */}
        <RangeBar start={myStart} end={myEnd} color="rgba(59,130,246,0.3)" yPos={0} height="50%" />
        {/* Their working hours - bottom half */}
        <RangeBar start={theirStartInMyTz} end={theirEndInMyTz} color="rgba(245,158,11,0.3)" yPos="50%" height="50%" />
        {/* Overlap segments - full height */}
        {overlapSegments.map((seg, i) => (
          <div key={i} style={{
            position: "absolute", top: 0, height: "100%",
            left: `${(seg.start / 24) * 100}%`,
            width: `${((seg.end - seg.start) / 24) * 100}%`,
            background: "rgba(34,197,94,0.2)",
            border: "1px solid rgba(34,197,94,0.3)",
            borderRadius: 3,
          }} />
        ))}
        {/* Now indicator */}
        <div style={{
          position: "absolute", top: -2, bottom: -2,
          left: `${(currentHour / 24) * 100}%`,
          width: 2, background: "#fff",
          borderRadius: 1,
          boxShadow: "0 0 6px rgba(255,255,255,0.4)",
        }} />
      </div>
      {/* Hour labels */}
      <div style={{ position: "relative", height: 14, marginTop: 2 }}>
        {hourLabels.map(h => (
          <span key={h} style={{
            position: "absolute",
            left: `${(h / 24) * 100}%`,
            transform: "translateX(-50%)",
            fontSize: 9, color: "rgba(255,255,255,0.2)",
          }}>
            {h === 0 || h === 24 ? "12a" : h === 6 ? "6a" : h === 12 ? "12p" : "6p"}
          </span>
        ))}
      </div>
      <div style={{ display: "flex", justifyContent: "space-between", marginTop: 4 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 5 }}>
          <div style={{ width: 8, height: 8, borderRadius: 2, background: "rgba(59,130,246,0.5)" }} />
          <span style={{ fontSize: 10, color: "rgba(255,255,255,0.35)" }}>You (8a–6p)</span>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 5 }}>
          <div style={{ width: 8, height: 8, borderRadius: 2, background: "rgba(245,158,11,0.5)" }} />
          <span style={{ fontSize: 10, color: "rgba(255,255,255,0.35)" }}>Target (8a–6p)</span>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 5 }}>
          <div style={{ width: 8, height: 8, borderRadius: 2, background: overlapHours > 0 ? "rgba(34,197,94,0.4)" : "rgba(255,255,255,0.1)", border: `1px solid ${overlapHours > 0 ? "rgba(34,197,94,0.5)" : "rgba(255,255,255,0.15)"}` }} />
          <span style={{ fontSize: 10, color: "rgba(255,255,255,0.35)" }}>
            {overlapHours > 0 ? `${overlapHours}h overlap` : "No overlap"}
          </span>
        </div>
      </div>
    </div>
  );
}
