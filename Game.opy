import pygame
import random
import math

pygame.init()

try:
    screen = pygame.display.set_mode(
        (0, 0), pygame.FULLSCREEN
    )
except pygame.error:
    screen = pygame.display.set_mode((480, 900))

SW, SH = screen.get_size()
W, H = 480, 900
game = pygame.Surface((W, H))
clock = pygame.time.Clock()
V = pygame.Vector2
pygame.display.set_caption("Nimkith V5 - Portrait")

BG = (12, 18, 34)
GRID = (25, 35, 54)
CYAN = (45, 215, 255)
WHITE = (240, 248, 255)
RED = (255, 65, 95)
ORANGE = (255, 155, 45)
PURPLE = (175, 85, 255)
GREEN = (65, 235, 145)
GOLD = (255, 210, 65)
DARK = (28, 42, 65)
ICE = (120, 225, 255)
PINK = (255, 110, 190)

font = pygame.font.Font(None, 26)
small = pygame.font.Font(None, 20)
big = pygame.font.Font(None, 38)

arena = pygame.Rect(8, 60, 464, 540)
walls = [
    pygame.Rect(55, 185, 135, 22),
    pygame.Rect(285, 310, 130, 22),
    pygame.Rect(75, 445, 115, 22)
]

joy = V(105, 780)
jr = 82
fire = V(390, 810)
fr = 58
buttons = [V(245, 680), V(365, 680), V(245, 800)]
names = ["DASH", "ICE", "SHIELD"]
colors = [GOLD, ICE, PURPLE]
cool_times = [4, 10, 12]
enemy_colors = [RED, ORANGE, PURPLE]
enemy_hp = [3, 2, 6]
enemy_speed = [95, 135, 70]
TOTAL = 50

def circle(color, p, r, width=0):
    pygame.draw.circle(
        game, color, (int(p[0]), int(p[1])),
        max(1, int(r)), width
    )

def label(msg, f, color, p):
    img = f.render(str(msg), True, color)
    game.blit(img, img.get_rect(center=(int(p[0]), int(p[1]))))

def line(color, a, b, width=1):
    pygame.draw.line(game, color, a, b, width)

def blocked(p, r):
    if not arena.inflate(-2*r, -2*r).collidepoint(p):
        return True
    return any(w.inflate(2*r, 2*r).collidepoint(p)
               for w in walls)

def move(p, delta, r):
    q = p.copy()
    for axis in (0, 1):
        test = q.copy()
        test[axis] += delta[axis]
        if not blocked(test, r):
            q = test
    return q

def clear_line(a, b, r):
    n = max(1, math.ceil(a.distance_to(b)/8))
    return all(not blocked(a.lerp(b, i/n), r)
               for i in range(n+1))

def safe_pos(others, r=18):
    for _ in range(150):
        p = V(random.randint(32, 448),
              random.randint(88, 572))
        if not blocked(p, r) and all(
            p.distance_to(q) > 55 for q in others
        ):
            return p
    return None

def spawn_enemy():
    global spawned
    if spawned >= TOTAL:
        return
    p = safe_pos([player, nimkith] +
                 [e["p"] for e in enemies])
    if p is None:
        return
    k = spawned % 3
    enemies.append({"p": p, "kind": k, "hp": enemy_hp[k]})
    spawned += 1

def reset():
    global player, nimkith, enemies, fruits, shots
    global lives, wins, score, spawned, stick, joy_id, fire_id
    global facing, dash_dir, cooldown, freeze, shield, dash
    global inv, fire_cd, state
    player = V(240, 530)
    nimkith = V(240, 112)
    enemies, fruits, shots = [], [], []
    lives, wins, score, spawned = 3, 0, 0, 0
    stick, facing, dash_dir = V(), V(0, -1), V(0, -1)
    joy_id = fire_id = None
    cooldown = [0, 0, 0]
    freeze = shield = dash = inv = fire_cd = 0
    state = "playing"
    for _ in range(4):
        spawn_enemy()
    for _ in range(4):
        p = safe_pos([player, nimkith] + fruits, 12)
        if p is not None:
            fruits.append(p)

def ability(i):
    global dash, dash_dir, freeze, shield
    if state != "playing" or cooldown[i] > 0:
        return
    cooldown[i] = cool_times[i]
    if i == 0:
        dash, dash_dir = .25, facing.copy()
    elif i == 1:
        freeze = 3
    else:
        shield = 4

def pointer(kind, p, pid):
    global stick, joy_id, fire_id
    if kind == "down":
        if state != "playing":
            reset()
            return
        if p.distance_to(joy) < jr+18:
            if joy_id is None:
                joy_id = pid
                stick = p-joy
        elif p.distance_to(fire) < fr+10:
            fire_id = pid
        else:
            for i, b in enumerate(buttons):
                if p.distance_to(b) < 49:
                    ability(i)
                    break
    elif kind == "move" and pid == joy_id:
        stick = p-joy
    elif kind == "up":
        if pid == joy_id:
            joy_id, stick = None, V()
        if pid == fire_id:
            fire_id = None
    if stick.length() > jr:
        stick.scale_to_length(jr)

def human(p, color, t, size=1):
    step = math.sin(t*9)*4*size
    circle(DARK, p+V(2, 7), 19*size)
    for side in (-1, 1):
        line(color, p+V(side*4, 5)*size,
             p+V(side*8, 16)*size+V(0, side*step), 5)
        line(color, p+V(side*6, -3)*size,
             p+V(side*14, 5)*size, 4)
    pygame.draw.rect(game, color,
        (int(p.x-8*size), int(p.y-6*size),
         int(16*size), int(17*size)), border_radius=5)
    circle(WHITE, p+V(0, -12)*size, 8*size)
    circle(color, p+V(0, -17)*size, 7*size)

def button(p, r, color, name, remaining=0):
    circle(BG, p+V(0, 4), r+5)
    circle(DARK, p, r+3)
    circle((65, 70, 90) if remaining > 0 else color, p, r)
    circle(WHITE, p, r, 2)
    label(math.ceil(remaining) if remaining > 0 else name,
          font, WHITE, p)

reset()
running = True
t = 0

while running:
    dt = min(clock.tick(60)/1000, .05)
    t += dt

    for e in pygame.event.get():
        if e.type == pygame.QUIT:
            running = False
        elif e.type == pygame.KEYDOWN:
            if e.key == pygame.K_ESCAPE:
                running = False
            elif e.key == pygame.K_r and state != "playing":
                reset()
            elif e.key in (pygame.K_1, pygame.K_2, pygame.K_3):
                ability(e.key-pygame.K_1)
        elif e.type in (pygame.FINGERDOWN, pygame.FINGERMOTION,
                        pygame.FINGERUP):
            kind = {pygame.FINGERDOWN: "down",
                    pygame.FINGERMOTION: "move",
                    pygame.FINGERUP: "up"}[e.type]
            pointer(kind, V(e.x*W, e.y*H), ("finger", e.finger_id))
        elif e.type in (pygame.MOUSEBUTTONDOWN, pygame.MOUSEBUTTONUP,
                        pygame.MOUSEMOTION):
            if getattr(e, "touch", False):
                continue
            p = V(e.pos[0]*W/SW, e.pos[1]*H/SH)
            if e.type == pygame.MOUSEMOTION:
                pointer("move", p, "mouse")
            elif e.button == 1:
                pointer("down" if e.type == pygame.MOUSEBUTTONDOWN
                        else "up", p, "mouse")

    if state == "playing":
        keys = pygame.key.get_pressed()
        cooldown = [max(0, c-dt) for c in cooldown]
        freeze = max(0, freeze-dt)
        shield = max(0, shield-dt)
        inv = max(0, inv-dt)
        fire_cd = max(0, fire_cd-dt)
        direction = stick/jr
        if direction.length() < .08:
            direction = V(
                int(keys[pygame.K_RIGHT])-int(keys[pygame.K_LEFT]),
                int(keys[pygame.K_DOWN])-int(keys[pygame.K_UP]))
        if direction.length() > 1:
            direction = direction.normalize()
        if direction.length_squared() > 0:
            facing = direction.normalize()
        if dash > 0:
            dash = max(0, dash-dt)
            player = move(player, dash_dir*600*dt, 18)
        else:
            player = move(player, direction*180*dt, 18)

        if freeze <= 0:
            for enemy in enemies:
                p = enemy["p"]
                k = enemy["kind"]
                d = player-p
                if d.length_squared() > 1:
                    d = d.normalize()
                    if not clear_line(p, player, 18):
                        side = V(-d.y, d.x)
                        if blocked(p+side*25, 18):
                            side = -side
                        d = (d+side*1.8).normalize()
                    enemy["p"] = move(p, d*enemy_speed[k]*dt, 18)

        if enemies and (fire_id is not None or keys[pygame.K_SPACE]):
            target = min(enemies, key=lambda e:
                         e["p"].distance_squared_to(player))
            aim = target["p"]-player
            if fire_cd <= 0 and aim.length_squared() > 0:
                shots.append([player.copy(), aim.normalize()*480])
                fire_cd = .19

        for shot in shots[:]:
            p, vel = shot
            p += vel*dt
            if blocked(p, 4):
                shots.remove(shot)
                continue
            for enemy in enemies[:]:
                if p.distance_to(enemy["p"]) < 23:
                    shots.remove(shot)
                    enemy["hp"] -= 1
                    if enemy["hp"] <= 0:
                        enemies.remove(enemy)
                        wins += 1
                    break

        for p in fruits[:]:
            if player.distance_to(p) < 28:
                fruits.remove(p)
                score += 1
        if len(fruits) < 4:
            p = safe_pos([player, nimkith]+fruits, 12)
            if p is not None:
                fruits.append(p)

        if len(enemies) < 4:
            spawn_enemy()

        if inv <= 0 and shield <= 0 and dash <= 0:
            if any(player.distance_to(e["p"]) < 34 for e in enemies):
                lives -= 1
                inv = 2
                if lives <= 0:
                    state = "lost"
                    stick, joy_id, fire_id = V(), None, None
                else:
                    p = safe_pos([e["p"] for e in enemies]+[nimkith])
                    if p is not None:
                        player = p

        if wins == TOTAL and player.distance_to(nimkith) < 38:
            state = "won"
            stick, joy_id, fire_id = V(), None, None

    game.fill(BG)
    for x in range(8, 473, 24):
        line(GRID, (x, 60), (x, 600))
    for y in range(60, 601, 24):
        line(GRID, (8, y), (472, y))
    pygame.draw.rect(game, CYAN, arena, 2, border_radius=10)

    for w in walls:
        pygame.draw.rect(game, DARK, w.move(3, 5), border_radius=6)
        pygame.draw.rect(game, (105, 65, 165), w, border_radius=6)
        pygame.draw.rect(game, PURPLE, w, 2, border_radius=6)
        line(WHITE, (w.left+7, w.top+4), (w.right-7, w.top+4), 2)

    for p in fruits:
        q = p+V(0, math.sin(t*3+p.x)*2)
        circle((80, 60, 35), q, 15)
        circle(GOLD, q, 10)
        circle(WHITE, q+V(-3, -4), 3)
        line(GREEN, q+V(0, -8), q+V(5, -15), 4)

    circle((85, 35, 75), nimkith, 29)
    circle(PINK, nimkith, 28, 2)
    human(nimkith, PINK, t)
    label("NIMKITH", small, PINK, nimkith+V(0, 35))
    label("LOCKED" if wins < TOTAL else "RESCUE!",
          small, GOLD if wins < TOTAL else GREEN, nimkith+V(0, 52))

    for enemy in enemies:
        k, p = enemy["kind"], enemy["p"]
        color = ICE if freeze > 0 else enemy_colors[k]
        human(p, color, t, 1.15 if k == 2 else 1)
        bar = pygame.Rect(int(p.x-20), int(p.y-34), 40, 6)
        pygame.draw.rect(game, DARK, bar, border_radius=3)
        bar.width = int(40*enemy["hp"]/enemy_hp[k])
        pygame.draw.rect(game, color, bar, border_radius=3)

    if inv <= 0 or int(inv*10)%2 == 0:
        human(player, CYAN, t)
    if shield > 0:
        circle(PURPLE, player, 32, 3)
        circle(WHITE, player, 28, 1)
    if dash > 0:
        line(CYAN, player-dash_dir*40, player, 8)
    for p, vel in shots:
        circle((30, 90, 145), p, 10)
        circle(CYAN, p, 6)
        circle(WHITE, p, 3)

    pygame.draw.rect(game, DARK, (8, 8, 464, 44), border_radius=9)
    label(f"HP: {lives}    KOs: {wins}/{TOTAL}    Fruit: {score}",
          font, WHITE, (240, 30))

    pygame.draw.rect(game, (17, 25, 43), (0, 610, W, 290))
    line(CYAN, (0, 610), (W, 610), 2)
    label("Go to Nimkith!" if wins == TOTAL else
          "Freeze active" if freeze > 0 else
          "Shield active" if shield > 0 else "Rescue mission",
          small, PINK if wins == TOTAL else WHITE, (105, 645))

    circle(DARK, joy, jr+5)
    circle((40, 70, 95), joy, jr)
    circle(CYAN, joy, jr, 2)
    circle((70, 115, 145), joy, jr-15, 2)
    circle(CYAN, joy+stick, 31)
    circle(WHITE, joy+stick+V(-7, -7), 6)
    button(fire, fr, (20, 140, 195), "FIRE")
    for i, b in enumerate(buttons):
        button(b, 48, colors[i], names[i], cooldown[i])

    if state != "playing":
        panel = pygame.Rect(35, 235, 410, 180)
        pygame.draw.rect(game, DARK, panel, border_radius=16)
        pygame.draw.rect(game, CYAN, panel, 3, border_radius=16)
        label("MISSION COMPLETE" if state == "won" else "GAME OVER",
              big, GREEN if state == "won" else RED, (240, 275))
        label("Nimkith rescued!" if state == "won" else f"KOs: {wins}/{TOTAL}",
              font, PINK, (240, 325))
        label("Tap to restart", font, WHITE, (240, 375))

    screen.blit(pygame.transform.scale(game, (SW, SH)), (0, 0))
    pygame.display.flip()

pygame.quit()
