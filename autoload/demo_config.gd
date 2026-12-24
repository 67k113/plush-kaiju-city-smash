extends Node

const LIMIT = 140.0
const RING = 50.0
const RUIN_LIMIT = 122.0
const GOAL = 90_000_000
const MAX_HP = 1000
const SPEED = 22.0
const JUMP_HEIGHT = 42.0
const BUFFER = 0.15
const PUNCH = [120,120,260]
const STOPS = [0.05,0.05,0.08]
const SHAKE = [0.35,0.35,0.55]
const SLAM = {radius=45.0, damage=320, stop=0.09, trauma=0.75}
const TANK = {reach=16.0, radius=42.0, damage=450, usd=1500000}
const DOMINO = 400
const CHAIN_DELAY = 0.2
const SETTLE = 4.0
const POLICE = {usd=800000, cap=15000000, thresholds=[0,20,50,80], counts=[0,3,6,8], intervals=[0,8,8,7]}
const WATER = {hp=80, reach=45, speed=0.8, dps=8, dry=2.0}
const HARPOON = {hp=80, reach=55, slow=0.25, limit=3, dps=14, snap=75, presses=3}
const MISSILE = {hp=180, near=90, far=160, delay=1.8, diameter=18, damage=110, stun=0.5, immunity=3.0}
const HOOK_HOLD := .12
const ROPE = {charges=2, refill=7.0, angle=40, near=25, far=140, min_y=15.0, slide=65, limit=132, shield=0.8, speed=58, arch=16, damage=220, timeout=1.0, tolerance=4}
const COTTON = {threshold=400, chance=0.40, pity=0.85, heal=300, warning=300}
const BALL = {chance=0.35, radius=28, duration=7.0, interval=0.35, damage=160}


# The outer floors take one structural hit per shock wave until the supports are exposed.
const FLOOR_STRENGTH = {tower=1280, shop=640}
const PUNCH_RECOVERY = [0.56,0.56,0.9]
const SWEEP_RECOVERY = 1.03
# A short hop cracks the supports. Committing to the full arc drives through them.
static func dive_damage(height: float) -> int:
	var energy := clampf(height/JUMP_HEIGHT,0.,1.)
	return roundi(lerpf(84.,SLAM.damage,pow(energy,3.8)))

const SLAM_RECOVERY = 1.63
const SLAM_CYCLE = 2.00
