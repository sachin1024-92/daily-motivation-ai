"""Week 3 House Builder: put the 3D view in front of each plan-build Reel.

raw/NN.mp4 (plan build, 23 s) + raw/(NN+7).mp4 (3D extrusion, 20 s) ->
housebuilder/NN.mp4 = 3D 15.5-19.0 s ("...Now watch it get drawn.") then the plan reel,
joined with a 0.3 s crossfade. Re-run after render_planbuild/render_extrude write into raw/.
"""
import json, os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
HB = os.path.join(HERE, "housebuilder")
RAW = os.path.join(HB, "raw")
A, B, XF = 15.5, 19.0, 0.3
for n in range(1, 8):
    plan, ext, out = os.path.join(RAW, f"{n:02d}.mp4"), os.path.join(RAW, f"{n + 7:02d}.mp4"), os.path.join(HB, f"{n:02d}.mp4")
    d = B - A
    fc = (f"[1:v]trim={A}:{B},setpts=PTS-STARTPTS[o];[1:a]atrim={A}:{B},asetpts=PTS-STARTPTS[oa];"
          f"[o][0:v]xfade=transition=fade:duration={XF}:offset={d - XF}[v];"
          f"[oa][0:a]acrossfade=d={XF}[a]")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", plan, "-i", ext, "-filter_complex", fc,
                    "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p",
                    "-crf", "18", "-preset", "medium", "-r", "30", "-c:a", "aac", "-b:a", "128k", "-ar", "48000",
                    "-movflags", "+faststart", out], check=True)
    man = json.load(open(os.path.join(RAW, f"{n:02d}.json")))
    man["file"] = os.path.relpath(out, os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
    json.dump(man, open(os.path.join(HB, f"{n:02d}.json"), "w"), ensure_ascii=False, indent=2)
    print(n, round(os.path.getsize(out) / 1e6, 1), "MB")
