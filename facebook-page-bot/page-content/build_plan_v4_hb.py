"""Week 3 (21-27 Dec 2026) House Builder plans -> plan_v4.json pages[0].

Posts 1-7: PLAN-BUILD REEL (Plans 15-21). Posts 8-14: PLAN TO 3D EXTRUSION REEL of
posts 1-7; v4/compose_hb.py cuts the 3D view to the front of each plan reel, so
every week-3 Reel opens on the finished house and then draws the plan.
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "v2"))

COMPASS = {"East": {"bottom": "E", "left": "S", "right": "N", "top": "W"},
           "North": {"bottom": "N", "left": "E", "right": "W", "top": "S"},
           "West": {"bottom": "W", "left": "N", "right": "S", "top": "E"}}
SB = {"front": 3, "sides": 2, "rear": 2}
RATE = (1800, 2800)

PLANS = [
 dict(n=15, w=30, d=40, facing="West", config="2BHK", vastu=False,
  hook="30x40 west facing. 2BHK with the master at the front?",
  rooms=[["Sit-out",2,3,14,5],["Master Bedroom",16,3,12,12],["Living",2,8,14,12],["Wardrobe",16,15,5,5],
         ["Attached Toilet",21,15,7,5],["Passage",2,20,26,3],["Bedroom 2",2,23,10,11],["Toilet 2",2,34,6,4],
         ["Wardrobe 2",8,34,4,4],["Dining",12,23,7,10],["Store",12,33,7,5],["Kitchen",19,23,9,10],["Utility",19,33,9,5]],
  doors=[["Sit-out|road",7,3,"x",4],["Sit-out|Living",7,8,"x",3.5],["Living|Master Bedroom",16,10,"y",3],
         ["Master Bedroom|Wardrobe",17,15,"x",2.5],["Master Bedroom|Attached Toilet",22,15,"x",2.5],
         ["Living|Passage",8,20,"x",3],["Passage|Bedroom 2",5,23,"x",3],["Passage|Dining",13,23,"x",4],
         ["Dining|Kitchen",19,25,"y",3],["Bedroom 2|Toilet 2",3,34,"x",2.5],["Bedroom 2|Wardrobe 2",8.75,34,"x",2.5],
         ["Dining|Store",14,33,"x",2.5],["Kitchen|Utility",22,33,"x",2.5]],
  highlight=["Master Bedroom","Utility"],
  caption="30x40 west facing 2BHK, drawn to scale: master bedroom at the front with its own toilet, kitchen and utility at the back, one 3 ft passage joining everything.\n\nMaster bedroom at the front or at the back: which would you pick?\n\n#30x40houseplan #westfacinghouse #2bhkhouseplan"),
 dict(n=16, w=25, d=45, facing="North", config="2BHK", vastu=True,
  hook="25x45 north facing. 2BHK, pooja in the north-east?",
  rooms=[["Pooja",2,3,4,5],["Sit-out",6,3,17,5],["Living",2,8,11,16],["Bedroom 2",13,8,10,11],["Wardrobe 2",13,19,4,5],
         ["Toilet 2",17,19,6,5],["Dining",2,24,10,9],["Wardrobe",12,24,5,6],["Attached Toilet",17,24,6,6],
         ["Master Bedroom",12,30,11,13],["Kitchen",2,33,10,10]],
  doors=[["Sit-out|road",12,3,"x",4],["Sit-out|Living",8,8,"x",3.5],["Living|Pooja",2.75,8,"x",2.5],
         ["Living|Bedroom 2",13,14,"y",3],["Bedroom 2|Wardrobe 2",13.75,19,"x",2.5],["Bedroom 2|Toilet 2",18,19,"x",2.5],
         ["Living|Dining",5,24,"x",4],["Dining|Master Bedroom",12,30.25,"y",2.5],["Master Bedroom|Wardrobe",13,30,"x",2.5],
         ["Master Bedroom|Attached Toilet",18,30,"x",2.5],["Kitchen|Dining",5,33,"x",3]],
  highlight=["Pooja","Kitchen"],
  caption="25x45 north facing 2BHK, drawn to scale: pooja in the north-east, kitchen in the south-east, master bedroom in the south-west, and both bedrooms get their own toilet.\n\nWould you keep the pooja at the entrance or move it inside?\n\n#25x45houseplan #northfacinghouse #2bhkhouseplan"),
 dict(n=17, w=40, d=50, facing="East", config="3BHK + car parking", vastu=True, parking=True,
  hook="40x50 east facing. 3BHK, car inside, all toilets on an outside wall?",
  rooms=[["Car Parking",2,3,12,18],["Sit-out",14,3,18,5],["Pooja",32,3,6,5],["Living",14,8,14,13],["Bedroom 3",28,8,10,12],
         ["Store",28,20,4,6],["Toilet 3",32,20,6,6],["Kitchen",2,21,12,10],["Dining",14,21,14,10],["Utility",28,26,10,5],
         ["Passage",2,31,36,3],["Master Bedroom",2,34,13,14],["Wardrobe",15,34,6,6],["Attached Toilet",15,40,6,8],
         ["Bedroom 2",21,34,12,14],["Toilet 2",33,34,5,7],["Wardrobe 2",33,41,5,7]],
  doors=[["Sit-out|road",20,3,"x",4],["Sit-out|Living",20,8,"x",3.5],["Sit-out|Pooja",32,4,"y",2.5],
         ["Living|Car Parking",14,10,"y",3],["Living|Bedroom 3",28,12,"y",3],["Bedroom 3|Toilet 3",33,20,"x",2.5],
         ["Living|Dining",19,21,"x",4],["Kitchen|Dining",14,23,"y",3],["Dining|Store",28,22,"y",2.5],
         ["Dining|Utility",28,27.5,"y",2.5],["Dining|Passage",18,31,"x",3],["Passage|Master Bedroom",6,34,"x",3],
         ["Passage|Bedroom 2",24,34,"x",3],["Master Bedroom|Wardrobe",15,36,"y",2.5],
         ["Master Bedroom|Attached Toilet",15,43,"y",2.5],["Bedroom 2|Toilet 2",33,36,"y",2.5],
         ["Bedroom 2|Wardrobe 2",33,43,"y",2.5]],
  highlight=["Car Parking","Master Bedroom"],
  caption="40x50 east facing 3BHK with covered car parking, drawn to scale: kitchen in the south-east, master bedroom in the south-west, and all three toilets on an outside wall.\n\nWould you use the front bedroom as a guest room or a home office?\n\n#40x50houseplan #eastfacinghouse #3bhkhouseplan"),
 dict(n=18, w=30, d=50, facing="North", config="3BHK", vastu=True,
  hook="30x50 north facing. 3BHK off one central passage?",
  rooms=[["Pooja",2,3,4,5],["Sit-out",6,3,12,5],["Bedroom 3",18,3,10,12],["Living",2,8,16,13],["Wardrobe 3",18,15,4,6],
         ["Toilet 3",22,15,6,6],["Passage",14,21,3,27],["Dining",2,21,12,11],["Utility",2,32,12,4],["Kitchen",2,36,12,12],
         ["Bedroom 2",17,21,11,10],["Attached Toilet",17,31,5,6],["Toilet 2",22,31,6,6],["Master Bedroom",17,37,11,11]],
  doors=[["Sit-out|road",10,3,"x",4],["Sit-out|Living",10,8,"x",3.5],["Living|Pooja",2.75,8,"x",2.5],
         ["Living|Bedroom 3",18,10,"y",3],["Bedroom 3|Wardrobe 3",18.75,15,"x",2.5],["Bedroom 3|Toilet 3",23,15,"x",2.5],
         ["Living|Passage",14.25,21,"x",2.5],["Living|Dining",6,21,"x",4],["Dining|Passage",14,24,"y",3],
         ["Kitchen|Utility",6,36,"x",2.5],["Kitchen|Passage",14,40,"y",3],["Passage|Bedroom 2",17,24,"y",3],
         ["Bedroom 2|Toilet 2",23,31,"x",2.5],["Passage|Master Bedroom",17,40,"y",3],
         ["Master Bedroom|Attached Toilet",18,37,"x",2.5]],
  highlight=["Passage","Kitchen"],
  caption="30x50 north facing 3BHK, drawn to scale: one 3 ft passage runs down the middle, kitchen in the south-east, master bedroom in the south-west, and every bedroom has its own toilet.\n\nCentral passage or rooms opening off the living room: which do you prefer?\n\n#30x50houseplan #northfacinghouse #3bhkhouseplan"),
 dict(n=19, w=20, d=60, facing="East", config="2BHK", vastu=False,
  hook="20x60 east facing. Only 16 ft wide inside. 2BHK?",
  rooms=[["Sit-out",2,3,12,5],["Pooja",14,3,4,5],["Living",2,8,16,12],["Dining",2,20,9,10],["Kitchen",11,20,7,10],
         ["Passage",2,30,3,28],["Bedroom 2",5,30,13,11],["Attached Toilet",5,41,7,6],["Toilet 2",12,41,6,6],
         ["Master Bedroom",5,47,13,11]],
  doors=[["Sit-out|road",6,3,"x",4],["Sit-out|Living",6,8,"x",3.5],["Living|Pooja",15,8,"x",2.5],
         ["Living|Dining",5,20,"x",4],["Kitchen|Dining",11,23,"y",3],["Dining|Passage",2.5,30,"x",2.2],
         ["Passage|Bedroom 2",5,33,"y",3],["Bedroom 2|Toilet 2",13,41,"x",2.5],["Passage|Master Bedroom",5,50,"y",3],
         ["Master Bedroom|Attached Toilet",6,47,"x",2.5]],
  highlight=["Passage","Kitchen"],
  caption="20x60 east facing 2BHK, drawn to scale: a long narrow plot, so a 3 ft side passage does the work and every room still gets a full-width wall.\n\nNarrow plots: side passage or rooms one behind the other?\n\n#20x60houseplan #eastfacinghouse #2bhkhouseplan"),
 dict(n=20, w=30, d=60, facing="North", config="3BHK + car parking", vastu=True, parking=True,
  hook="30x60 north facing. 3BHK and a car inside?",
  rooms=[["Pooja",2,3,4,5],["Sit-out",6,3,10,5],["Car Parking",16,3,12,18],["Living",2,8,14,13],["Passage",13,21,3,37],
         ["Bedroom 3",2,21,11,11],["Dining",2,32,11,12],["Kitchen",2,44,11,10],["Utility",2,54,11,4],
         ["Bedroom 2",16,21,12,11],["Common Toilet",16,32,5,6],["Store",21,32,7,6],["Wardrobe",16,38,5,6],
         ["Attached Toilet",21,38,7,6],["Master Bedroom",16,44,12,14]],
  doors=[["Sit-out|road",9,3,"x",4],["Sit-out|Living",9,8,"x",3.5],["Living|Pooja",2.75,8,"x",2.5],
         ["Living|Car Parking",16,10,"y",3],["Living|Passage",13.25,21,"x",2.5],["Passage|Bedroom 3",13,24,"y",3],
         ["Passage|Dining",13,36,"y",4],["Dining|Kitchen",6,44,"x",3],["Kitchen|Utility",6,54,"x",2.5],
         ["Passage|Bedroom 2",16,24,"y",3],["Passage|Common Toilet",16,33,"y",2.5],["Bedroom 2|Store",23,32,"x",2.5],
         ["Master Bedroom|Wardrobe",17,44,"x",2.5],["Master Bedroom|Attached Toilet",22,44,"x",2.5],
         ["Passage|Master Bedroom",16,48,"y",3]],
  highlight=["Car Parking","Passage"],
  caption="30x60 north facing 3BHK with car parking, drawn to scale: parking in the north-west, pooja in the north-east, kitchen towards the south-east and the master bedroom in the south-west.\n\nLast week's 30x60 was east facing. Which facing is your plot?\n\n#30x60houseplan #northfacinghouse #3bhkhouseplan"),
 dict(n=21, w=35, d=45, facing="East", config="3BHK", vastu=True,
  hook="35x45 east facing. 3BHK, kitchen at the front?",
  rooms=[["Kitchen",2,3,10,10],["Sit-out",12,3,15,5],["Pooja",27,3,6,5],["Dining",12,8,8,12],["Living",20,8,13,12],
         ["Utility",2,13,10,7],["Passage",2,20,31,3],["Master Bedroom",2,23,11,13],["Bedroom 2",13,23,10,12],
         ["Bedroom 3",23,23,10,12],["Attached Toilet",2,36,6,7],["Wardrobe",8,36,5,7],["Toilet 2",13,35,6,8],
         ["Store",19,35,4,8],["Wardrobe 3",23,35,4,8],["Toilet 3",27,35,6,8]],
  doors=[["Sit-out|road",18,3,"x",4],["Sit-out|Living",22,8,"x",3.5],["Living|Pooja",28,8,"x",2.5],
         ["Living|Dining",20,12,"y",4],["Kitchen|Dining",12,9,"y",3],["Kitchen|Utility",5,13,"x",3],
         ["Dining|Passage",15,20,"x",3],["Living|Passage",25,20,"x",3],["Passage|Master Bedroom",6,23,"x",3],
         ["Passage|Bedroom 2",16,23,"x",3],["Passage|Bedroom 3",27,23,"x",3],["Master Bedroom|Attached Toilet",3,36,"x",2.5],
         ["Master Bedroom|Wardrobe",9,36,"x",2.5],["Bedroom 2|Toilet 2",14,35,"x",2.5],["Bedroom 2|Store",19.5,35,"x",2.5],
         ["Bedroom 3|Wardrobe 3",23.75,35,"x",2.5],["Bedroom 3|Toilet 3",28,35,"x",2.5]],
  highlight=["Kitchen","Passage"],
  caption="35x45 east facing 3BHK, drawn to scale: kitchen in the south-east corner at the front, master bedroom in the south-west, and three bedrooms in a row off one passage.\n\nKitchen at the front facing the road: yes or no?\n\n#35x45houseplan #eastfacinghouse #3bhkhouseplan"),
]

def dims(w, h):
    return f"{w:g}'×{h:g}'"

def build():
    from render_planbuild import validate_strict, inner_toilets
    posts, ext = [], []
    for i, p in enumerate(PLANS):
        bw, bd = p["w"] - 2 * SB["sides"], p["d"] - SB["front"] - SB["rear"]
        area = bw * bd
        lo, hi = round(area * RATE[0] / 1e5, 1), round(area * RATE[1] / 1e5, 1)
        title = f"{p['w']}x{p['d']} {p['facing']} Facing {p['config'].replace('car parking','Car Parking')} House Plan" + \
                (" (Vastu-friendly)" if p["vastu"] else "") + f" | Plan {p['n']} of 21"
        lines = [p["hook"], "setbacks: 3 ft front · 2 ft sides (indicative)"]
        for nm, x, y, w, h in p["rooms"]:
            if nm == "Passage":
                lines.append(f"Passage {min(w, h):g} ft")
            else:
                lines.append(f"{nm} {dims(w, h)}")
        d = {"plot_w_ft": p["w"], "plot_d_ft": p["d"], "facing": p["facing"], "config": p["config"],
             "coords": "x from left edge seen from road, y from road edge inward; feet",
             "compass_on_screen": COMPASS[p["facing"]], "setbacks_ft": SB, "room_format": "[name,x,y,w,h]",
             "rooms": p["rooms"], "door_format": "[roomA|roomB,x,y,runs_along,width_ft]", "doors": p["doors"],
             "builtup_sqft": area, "cost_inr_lakh": [lo, hi],
             "header": f"{p['w']}x{p['d']} {p['facing'].upper()} FACING {p['config'].upper()} · PLAN {p['n']}",
             "highlight": p["highlight"]}
        if p.get("parking"):
            d["parking_note"] = "car opening on the road edge of the Car Parking bay; draw as an opening, not a door"
        inner = inner_toilets(d)
        foot = (f"*₹{RATE[0]:,}–{RATE[1]:,}/sq ft (2026), construction only, excl. land, approvals, interiors. "
                "Setbacks per local bye-laws." + (" Vastu = convention." if p["vastu"] else "") +
                (" Inner toilets need a ventilation duct." if inner else ""))
        lines += [f"Ground built-up ≈ {area} sq ft" + (" incl. parking" if p.get("parking") else ""),
                  f"Est. ₹{lo}–{hi} lakh, construction only*", foot]
        errs = validate_strict(d)
        print(p["n"], title, "OK" if not errs else errs, "inner:", inner)
        if errs:
            raise SystemExit(1)
        posts.append({"format": "PLAN-BUILD REEL", "title": title, "on_screen_text": lines,
                      "caption": p["caption"], "data": json.dumps(d, ensure_ascii=False)})
        big = sorted([r for r in p["rooms"] if r[0] in ("Living", "Master Bedroom", "Kitchen")], key=lambda r: r[0])
        ext.append({"format": "PLAN TO 3D EXTRUSION REEL",
                    "title": f"Plan {p['n']} in 3D (opener for post {i + 1})",
                    "on_screen_text": [f"Plan {p['n']} in 3D", f"{p['w']}x{p['d']} {p['facing'].lower()} facing · {p['config']}",
                                       "walls up: 10 ft", " · ".join(f"{r[0].replace('Master Bedroom','Master')} {dims(r[3], r[4])}" for r in big),
                                       f"Ground built-up ≈ {area} sq ft", "Now watch it get drawn."],
                    "caption": p["caption"],
                    "data": json.dumps({"source_post": i + 1, "wall_height_ft": 10, "door_height_ft": 7,
                                        "camera": {"start": "top-down", "end": "isometric 30deg elevation, 45deg azimuth", "orbit_deg": 15},
                                        "header": f"PLAN {p['n']} IN 3D  ·  {p['w']}x{p['d']} {p['facing'].upper()} FACING {p['config'].upper()}"})})
    return posts + ext

if __name__ == "__main__":
    hb = build()
    out = os.path.join(HERE, "plan_v4.json")
    plan = json.load(open(out)) if os.path.exists(out) else {}
    plan.setdefault("diagnosis", "Week 2 (7-13 Dec): plan Reels reached ~200-325 each; photo/text posts 0-2; 4K AI-frame tip Reels 194, POV Reels 0-33; burst-posted Reels 0-1. Week 3: 1 Reel/day/page, opening on a finished visual (3D house / edited frame), posts >=3 h apart, no photo/text posts.")
    pages = plan.get("pages") or [{}, {}]
    pages[0] = {"page": "House Builder 3-D projects (1146791875179075)",
                "positioning": "Indian plot-size house plans, drawn to scale; each week-3 Reel opens on the 3D house, then draws the plan.",
                "posts": hb}
    plan["pages"] = pages
    plan.setdefault("user_actions", ["Like, comment and share each Reel in its first hour", "Invite friends to follow the Page"])
    json.dump(plan, open(out, "w"), indent=1, ensure_ascii=False)
    print("wrote", out)
