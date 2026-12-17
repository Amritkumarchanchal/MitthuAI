import AppKit
import SceneKit

// Mitthu's body. Ported from the StudyWell desktop pet (Pet.swift): the same
// SceneKit rig — head, eyes, ears, paws, feet, tail, sparks, a beach ball and
// a sleep "Z" — plus a parrot, which is who Mitthu is by default.
// Everything is built from primitives at run time; there are no image assets.
private func color(_ rgb: Int) -> NSColor {
    NSColor(srgbRed: CGFloat((rgb >> 16) & 255)/255,
            green: CGFloat((rgb >> 8) & 255)/255, blue: CGFloat(rgb & 255)/255, alpha: 1)
}

/// Pets you can pick for Mitthu (Settings → Mitthu). The parrot is the default.
let mitthuPets = ["🦜","🦊","🐼","🐱","🐶","🐥","🐯","🦉","🐰","🐨","🐵","🐧","🐘"]

final class Companion {
    let scene = SCNScene()
    let camera = SCNNode()
    let root = SCNNode(), head = SCNNode(), tail = SCNNode()
    var eyes = [SCNNode](), ears = [SCNNode](), paws = [SCNNode]()
    var sparks = [SCNNode]()
    private let heart=SCNNode()
    private var collar: SCNNode!
    private var tier=0
    func updateTier(_ value:Int) {
        guard value != tier else { return }
        tier=value
        let palette=[0x26c8b3,0x46b7fd,0x9372fa,0xff72ae,0xffb12d]
        collar.geometry?.firstMaterial?.diffuse.contents=color(palette[max(0,min(4,tier))])
    }
    var feet = [SCNNode]()
    let toy = SCNNode(), dream = SCNNode()
    let pet: String
    private let ink = 0x231932, ivory = 0xfff5df, coral = 0xff8e81

    @discardableResult
    private func piece(_ parent: SCNNode, _ geometry: SCNGeometry, _ rgb: Int,
                       _ x: CGFloat, _ y: CGFloat, _ z: CGFloat, shine: CGFloat = 0.12) -> SCNNode {
        let material = SCNMaterial()
        material.lightingModel = .blinn
        material.diffuse.contents = color(rgb)
        material.specular.contents = NSColor(white:shine,alpha:1)
        material.shininess = 0.43
        geometry.materials = [material]
        let n = SCNNode(geometry:geometry)
        n.position = SCNVector3(x,y,z)
        parent.addChildNode(n)
        return n
    }

    @discardableResult
    private func ball(_ parent: SCNNode, _ rgb: Int, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat,
                      _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, shine: CGFloat = 0.12) -> SCNNode {
        let sphere = SCNSphere(radius:1)
        sphere.segmentCount = a > 0.3 ? 48 : 26
        let n = piece(parent,sphere,rgb,x,y,z,shine:shine)
        n.scale = SCNVector3(a,b,c)
        return n
    }

    private func light(_ type: SCNLight.LightType, _ rgb: Int, _ power: CGFloat,
                       _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) {
        let n=SCNNode()
        let lamp=SCNLight()
        lamp.type=type
        lamp.color=color(rgb)
        lamp.intensity=power
        n.light=lamp
        n.position=SCNVector3(x,y,z)
        n.look(at:SCNVector3Zero)
        scene.rootNode.addChildNode(n)
    }

    private func pointyEar(_ node:SCNNode, _ fur:Int) {
        let outline=NSBezierPath()
        outline.move(to:NSPoint(x:-0.46,y:-0.02))
        outline.curve(to:NSPoint(x:-0.105,y:0.78),controlPoint1:NSPoint(x:-0.44,y:0.25),controlPoint2:NSPoint(x:-0.23,y:0.68))
        outline.curve(to:NSPoint(x:0.105,y:0.78),controlPoint1:NSPoint(x:-0.035,y:0.84),controlPoint2:NSPoint(x:0.035,y:0.84))
        outline.curve(to:NSPoint(x:0.46,y:-0.02),controlPoint1:NSPoint(x:0.23,y:0.68),controlPoint2:NSPoint(x:0.44,y:0.25))
        outline.close()
        for inner in [false,true] {
            let shell=SCNShape(path:outline,extrusionDepth:inner ? 0.08 : 0.28)
            shell.chamferRadius=inner ? 0.035 : 0.11
            let n=piece(node,shell,inner ? 0xffaca0 : fur,0,inner ? 0.04:0,inner ? 0.14:0)
            if inner { n.scale=SCNVector3(0.59,0.70,1) }
        }
    }

    init(_ name:String) {
        pet=name
        let colors=["🦜":0x2fbf5b,"🦊":0xff762b,"🐼":ivory,"🐱":0x9299cc,"🐶":0xe5a565,
                    "🐥":0xffcb29,"🐯":0xff982c,"🦉":0xae7059,"🐰":ivory,
                    "🐨":0xa6abbc,"🐵":0xa8623d,"🐧":0x32456b,"🐘":0x8db1db]
        let fur=colors[pet] ?? 0xff762b
        let parrot=pet=="🦜"
        let bird="🐧🦉🐥🦜".contains(pet)
        let pointed="🐱🦊".contains(pet)
        let lens=SCNCamera()
        lens.usesOrthographicProjection=true
        lens.orthographicScale = name=="🐰" ? 2.65 : 2.36
        camera.camera=lens
        camera.position=SCNVector3(0,0,8)
        scene.rootNode.addChildNode(camera)
        light(.ambient,0xffedff,390,0,1,0)
        light(.directional,0xfff1da,780,-4,7,6)
        light(.directional,0xb1ebff,460,5,1,3)
        light(.directional,0xc2fff5,1040,2,4,-4)
        scene.rootNode.addChildNode(root)
        root.addChildNode(head)
        if parrot {
            root.addChildNode(tail)
            tail.position=SCNVector3(0,-1.55,-0.55)
            ball(tail,0x1f8f45,0,-0.25,-0.2,0.26,0.62,0.16).eulerAngles.x = 0.55
            ball(tail,0x2f6fd8,0,-0.42,-0.42,0.18,0.48,0.12).eulerAngles.x = 0.75
        }
        if "🦊🐱🐯🐶".contains(pet) {
            root.addChildNode(tail)
            tail.position=SCNVector3(-0.45,-1.50,-0.6)
            ball(tail,fur,-0.68,0.43,0,0.40,0.74,0.44).eulerAngles.z = 0.84
            ball(tail,ivory,-1.07,0.78,0,0.31,0.44,0.34).eulerAngles.z = 0.65
        }
        ball(root,fur,0,-1.05,0,0.86,0.89,0.75)
        ball(root,ivory,0,-1.2,0.47,0.59,0.62,0.31)
        // Knitted teal collar, enamel charm and a pair of feet.
        ball(root,0x087973,0,-0.60,0.33,0.91,0.27,0.65)
        collar=ball(root,0x26c8b3,0,-0.51,0.37,0.94,0.23,0.64)
        ball(root,0xffb52d,0,-0.75,1.01,0.158,0.16,0.11,shine:0.55)
        ball(root,0xfff5b9,-0.035,-0.69,1.11,0.046,0.035,0.018)
        ball(head,fur,0,0,0,1.29,1.035,1.03)
        for side:CGFloat in [-1,1] {
            let ear=SCNNode()
            ears.append(ear)
            head.addChildNode(ear)
            ear.position=SCNVector3(0.80*side,0.61,-0.14)
            if pointed {
                pointyEar(ear,fur)
            } else if name=="🐰" {
                ear.position.x=0.57*side
                ball(ear,fur,0,0.52,0,0.315,0.82,0.27)
                ball(ear,0xffabbb,0,0.62,0.12,0.19,0.60,0.16)
            } else if name=="🐶" {
                ear.position.x=1.05*side
                ball(ear,0x834831,0,-0.39,0.29,0.405,0.79,0.39)
            } else if !bird {
                let big="🐨🐘🐵".contains(pet)
                if !big { ear.position=SCNVector3(side*0.89,0.75,-0.13) }
                if big { ear.position=SCNVector3(side*1.12,0.22,-0.22) }
                let w:CGFloat = big ? 0.60 : 0.39
                let h:CGFloat = name=="🐘" ? 0.78 : w
                ball(ear,name=="🐼" ? ink : fur,0,0,0,w,h,0.26)
                ball(ear,name=="🐼" ? 0x503648 : 0xffb1ab,0,0,0.08,w*0.7,h*0.7,0.21)
            } else if name=="🐥" {
                ball(head,fur,side*0.08,1.01,0,0.105,0.23,0.13).eulerAngles.z = -side*0.55
            }
            if "🐧🦉🐵".contains(pet) {
                ball(head,ivory,side*0.42,-0.06,0.60,0.61,0.71,0.41)
            }
            if name=="🐼" {
                ball(head,0x352c44,side*0.55,0,0.88,0.365,0.42,0.16).eulerAngles.z=side*0.48
            }
            if "🦊🐱🐯🐶".contains(pet) {
                ball(head,ivory,side*0.60,-0.48,0.41,0.66,0.37,0.47).eulerAngles.z=side*0.28
            }
            if name=="🐯" || name=="🐱" {
                for i in 0...1 {
                    ball(head,0x4b3549,side*1.06,0.12-CGFloat(i)*0.23,0.56,0.18,0.048,0.07).eulerAngles.z=side*0.25
                }
            }
            let eye=SCNNode()
            eye.position=SCNVector3(side*0.51,0.015,0.998)
            eyes.append(eye)
            head.addChildNode(eye)
            ball(eye,ink,0,0,0,0.199,0.24,0.145,shine:0.33)
            ball(eye,0xffffff,-0.051,0.085,0.13,0.052,0.055,0.024)
            ball(eye,0xb8ddff,0.065,-0.072,0.132,0.026,0.026,0.016)
            if !bird && name != "🐼" {
                ball(head,ivory,side*0.52,0.39,0.878,0.113,0.052,0.038).eulerAngles.z=side*0.18
            }
            ball(head,coral,side*0.80,-0.22,0.851,0.138,0.068,0.04).eulerAngles.y=side*0.38
            let paw=SCNNode()
            paws.append(paw)
            root.addChildNode(paw)
            paw.position=SCNVector3(side*0.73,-0.86,0.28)
            ball(paw,pet=="🐼" ? ink : fur,0,-0.16,0.12,0.235,0.385,0.24)
            ball(paw,ivory,0,-0.39,0.18,0.237,0.225,0.24)
            feet.append(ball(root,parrot ? 0x9a8f88 : bird ? 0xff972d : ivory,side*0.45,-1.77,0.35,0.366,0.27,0.44))
        }
        if parrot {
            // A red-and-yellow crest and a pale face patch around the eyes.
            for (i,c) in [0xff4d4d,0xffc93c,0xff7a2d].enumerated() {
                let f=CGFloat(i)-1
                ball(head,c,f*0.20,1.16-abs(f)*0.08,0.05-abs(f)*0.05,0.13,0.36,0.13).eulerAngles.z = -f*0.45
            }
            for side:CGFloat in [-1,1] {
                ball(head,0xe9ffe6,side*0.50,0.04,0.80,0.36,0.40,0.26)
            }
        }
        if pet=="🐯" {
            for x:CGFloat in [-0.24,0,0.24] {
                ball(head,0x613528,x,0.76,0.665,0.066,0.234,0.085).eulerAngles.x = -0.8
            }
        }
        if pet=="🐘" {
            ball(head,fur,0,-0.42,1.02,0.17,0.50,0.24)
            ball(head,fur,0.105,-0.79,1.10,0.24,0.14,0.18)
        } else if parrot {
            // Hooked beak: an upper bill that curls down over a small lower one.
            ball(head,0xffb52d,0,-0.16,1.05,0.26,0.21,0.28,shine:0.45)
            ball(head,0xf29b16,0,-0.40,1.17,0.13,0.15,0.13,shine:0.4).eulerAngles.x = 0.5
            ball(head,0x4a3a2a,0,-0.40,0.95,0.13,0.08,0.12)
        } else if bird {
            ball(head,0xff9231,0,-0.20,1.02,0.21,0.132,0.22)
        } else {
            ball(head,ivory,0,-0.365,0.86,0.525,0.341,0.27)
            let koala=pet=="🐨"
            ball(head,pet=="🐰" ? coral : ink,0,-0.204,1.12,0.128,koala ? 0.205 : 0.097,0.095)
            for i in -8...8 {
                let f=CGFloat(i)/8
                ball(head,ink,0.146*f,-0.468+0.071*f*f,1.121,0.019,0.019,0.016,shine:0)
            }
        }
        for i in 0..<5 {
            let star=SCNNode()
            root.addChildNode(star)
            for a in [0,1] {
                ball(star,i%2==0 ? 0xffdd66 : 0x7affed,0,0,0,0.034,0.135,0.038).eulerAngles.z = CGFloat(a)*1.571
            }
            sparks.append(star)
        }
        // A rolling beach ball and a drifting sleep glyph live in world space.
        scene.rootNode.addChildNode(toy)
        ball(toy,0xff7046,0,0,0,0.32,0.32,0.32)
        ball(toy,ivory,0,0,0,0.33,0.12,0.33)
        ball(toy,0x22c8bc,0,0.10,0,0.31,0.14,0.31)
        let z=SCNText(string:"Z",extrusionDepth:0.6)
        z.font=NSFont.boldSystemFont(ofSize:16)
        z.flatness=0.3
        scene.rootNode.addChildNode(dream)
        piece(dream,z,0x81e9ef,0,0,0)
        let path=NSBezierPath()
        for i in 0...72 {
            let angle=CGFloat(i) * .pi / 36
            let x=sin(angle)
            let y=13*cos(angle)-5*cos(2*angle)-2*cos(3*angle)-cos(4*angle)
            let point=NSPoint(x:0.42*x*x*x,y:y*0.026)
            if i==0 {path.move(to:point)} else {path.line(to:point)}
        }
        path.close()
        let shape=SCNShape(path:path,extrusionDepth:0.10)
        shape.chamferRadius=0.012
        scene.rootNode.addChildNode(heart)
        piece(heart,shape,0xff416c,0,0,0,shine:0.3)
        pose(2,0,0,10)
    }

    func pose(_ t:CGFloat,_ lookX:CGFloat,_ lookY:CGFloat,_ joy:CGFloat,
              reaction:String?=nil, progress:CGFloat=0, stride:CGFloat=0, walk:CGFloat=0, sleep:CGFloat=0, play:CGFloat=0, ballTime:CGFloat=0) {
        let cheer=reaction=="quest" || reaction=="xp"
        let support=reaction=="comeback"
        let strength=sin(progress * .pi)
        let beat=progress * .pi * (reaction=="xp" ? 6 : 4)
        let wave=cheer ? strength : max(0,1-joy/1.6)
        let bounce=abs(sin(joy*6))*wave
        root.position=SCNVector3(0,0.036*sin(t*2.7)+bounce*0.28,0)
        root.eulerAngles.y=0.080*lookX
        head.position=SCNVector3(0,0.44+0.025*sin(t*2.7),0)
        head.eulerAngles=SCNVector3(-lookY*0.16,lookX*0.22,0.053*sin(t*1.65)+0.16*wave)
        tail.eulerAngles.z=0.14*sin(t*4.6)+0.15*wave*sin(joy*14)
        let blink=abs((t+1.3).truncatingRemainder(dividingBy:3.75)-1.875)
        for i in 0...1 {
            let side:CGFloat=i==0 ? -1:1
            eyes[i].scale.y=max(0.085,min(1,blink*11))
            eyes[i].position.x=side*0.51+lookX*0.055
            eyes[i].position.y=0.015+lookY*0.046
            let flick=max(0,sin(t*1.94+side*0.25)-0.90)*1.9
            ears[i].eulerAngles.z = -side*((pet=="🐶" ? -0.19:0.28)+flick)
            let hello = i==1 ? max(wave,min(1,max(0,1.7-t))) : 0
            paws[i].eulerAngles.z=side*(0.23+hello*(2.14+0.36*sin(t*13)))
        }
        root.eulerAngles.y += walk * 0.93
        root.eulerAngles.z = -sleep*0.11
        root.position.y += abs(walk*sin(stride))*0.075
        head.position.y -= 0.29*sleep
        head.eulerAngles.x -= 0.34*sleep
        head.eulerAngles.z -= 0.32*sleep
        head.eulerAngles.y -= 0.36*walk
        let arc=ballTime.truncatingRemainder(dividingBy:1)
        let lift=4*arc*(1-arc)
        toy.position=SCNVector3(1.39+0.13*sin(ballTime * .pi),-1.76+1.22*lift,0.85)
        toy.scale=SCNVector3(play,play,play)
        toy.eulerAngles.z=ballTime*4
        toy.isHidden=play==0
        head.eulerAngles.y += play*0.32
        head.eulerAngles.x -= play*(0.32-lift*0.2)
        let drift=(t/2.8).truncatingRemainder(dividingBy:1)
        let k=sleep*sin(drift * .pi)*0.043
        dream.isHidden=sleep==0
        dream.position=SCNVector3(1.18+drift*0.35,0.29+drift*1.2,1.4)
        dream.scale=SCNVector3(k,k,k)
        for i in 0...1 {
            let side:CGFloat=i==0 ? -1:1
            let step=sin(stride)*walk*side
            feet[i].position.y = -1.77+max(0,cos(stride)*side)*abs(walk)*0.21
            feet[i].position.z = 0.35+step*0.41
            feet[i].eulerAngles.x = -step*0.34
            paws[i].eulerAngles.x = step*0.86 - sleep*0.74
            if i==1 { paws[i].eulerAngles.z += play*(0.88+0.58*lift) }
            eyes[i].scale.y=min(eyes[i].scale.y,1-0.92*sleep)
        }
        heart.isHidden = !support
        if support {
            heart.position=SCNVector3(1.6,0.56+progress*0.82,1.4)
            let size=strength*(0.94+0.12*sin(beat*2))
            heart.scale=SCNVector3(size,size,size)
            head.eulerAngles.z += strength*0.28
            head.eulerAngles.x -= strength*(0.14+0.15*sin(beat))
            paws[1].eulerAngles.z += strength*(1.88+0.32*sin(beat))
        } else if cheer {
            if reaction=="xp" {
                let u=progress*progress*(3-2*progress)
                root.eulerAngles.y += 2 * .pi * u
            }
            root.eulerAngles.z += 0.12*sin(beat)*strength
            root.position.y = 0.22*strength*abs(sin(beat))
            for i in 0...1 {
                paws[i].eulerAngles.z = (i==0 ? -1:1)*(0.23+strength*(2.24+0.22*sin(beat*2)))
            }
        }
        for (i,star) in sparks.enumerated() {
            let f=CGFloat(i)
            let phase=(joy+f*0.07).truncatingRemainder(dividingBy:1)
            let k=wave*abs(sin(phase*CGFloat.pi))*1.5
            star.scale=SCNVector3(k,k,k)
            star.eulerAngles.z=joy*2+f
            star.position=SCNVector3((i%2==0 ? -1:1)*(1.23+f*0.13),0.24+phase*1.6,1.60)
        }
    }
}

final class PetView: SCNView {
    private var model:Companion!
    private var ticker:Timer?
    private var started=0.0, lastTap = -10.0
    private var dx:CGFloat=0, dy:CGFloat=0
    var animate=false, tracking=false, celebrate=false, resident=false
    var dragAlways=false    // Mitthu can be dragged even when it isn't walking around
    var onMove:(()->Void)?
    var onClick:(()->Void)?
    var onDoubleClick:(()->Void)?
    var onRightClick:((NSEvent)->Void)?
    override func rightMouseDown(with event:NSEvent) { onRightClick?(event) }
    private var origin:NSPoint?
    private var moved=false
    private enum Activity { case rest, walk, play, nap }
    private var activity=Activity.rest
    private var since=0.0, duration=4.0
    private var walkFrom:CGFloat=0, distance:CGFloat=0
    private var cycle=0
    private var talking=false
    private var reaction:String?
    private var reactionStart=0.0
    private let reactionLength=2.8
    func reflect(xpTier:Int,effect:String?,motion:Bool) {
        model.updateTier(xpTier)
        guard let effect=effect, motion, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {return}
        reaction=effect
        reactionStart=CACurrentMediaTime()
        lastTap = -10.0
        rest(5)
    }
    func preparePet(_ pet:String) {
        model=Companion(pet)
        scene=model.scene
        pointOfView=model.camera
        backgroundColor = .clear
        scene?.background.contents=NSColor.clear
        antialiasingMode = .multisampling4X
        isPlaying=false
        setAccessibilityLabel("Mitthu — click for today")
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        ticker?.invalidate()
        guard window != nil, animate else { return }
        started=CACurrentMediaTime()
        since=started
        if celebrate { lastTap=started }
        scheduleFrames()
    }
    private func scheduleFrames() {
        ticker?.invalidate()
        guard (animate || reaction != nil),window != nil else {return}
        let fps:Double = !resident || talking || reaction != nil ? 60 : activity == .nap ? 8 : activity == .rest ? 20 : 36
        ticker=Timer.scheduledTimer(withTimeInterval:1/fps,repeats:true) { [weak self] _ in self?.frameStep() }
    }
    private func rest(_ seconds:Double) {
        since=CACurrentMediaTime()
        activity = .rest
        duration=seconds
        scheduleFrames()
    }
    func setTalking(_ active:Bool, cheer:Bool=false) {
        talking=active
        rest(5)
        if active && cheer { lastTap=since }
    }
    private func advance(_ now:Double,_ window:NSWindow) {
        if activity != .rest { rest(.random(in:6...14)); return }
        let routine:[Activity]=[.walk,.play,.walk,.nap,.walk,.play,.nap]
        activity=routine[cycle % routine.count]
        cycle+=1
        since=now
        switch activity {
        case .walk:
            guard let area=window.screen?.visibleFrame else {rest(5);return}
            walkFrom=window.frame.minX
            let lower=area.minX+6, upper=area.maxX-window.frame.width-6
            let heading:CGFloat=walkFrom-lower<110 ? 1 : upper-walkFrom<110 ? -1 : Bool.random() ? 1 : -1
            distance=max(lower,min(upper,walkFrom+heading*CGFloat.random(in:140...370)))-walkFrom
            duration=max(2,Double(abs(distance)/bounds.width)*2.5)
        case .nap: duration = .random(in:22...55)
        case .play: duration=7
        case .rest: break
        }
        scheduleFrames()
    }
    private func frameStep() {
        guard let window=window,window.isVisible else { return }
        let now=CACurrentMediaTime()
        let fraction=min(1,(now-reactionStart)/reactionLength)
        if reaction != nil && fraction>=1 {
            reaction=nil
            scheduleFrames()
            if !animate {
                model.pose(2,0,0,10)
                needsDisplay=true
                return
            }
        }
        if resident && !talking && origin==nil && now-since>=duration { advance(now,window) }
        let elapsed=CGFloat(max(0,now-since))
        let transition=min(1,max(0,min(elapsed,CGFloat(duration)-elapsed)*1.6))
        var walk:CGFloat=0, stride:CGFloat=0
        if activity == .walk {
            let u=min(1,elapsed/CGFloat(duration))
            let offset=distance*u*u*(3-2*u)
            walk=(distance>0 ? 1:-1)*transition
            stride=abs(offset)/bounds.width*19
            let x=(walkFrom+offset).rounded()
            if x != window.frame.minX { window.setFrameOrigin(NSPoint(x:x,y:window.frame.minY)) }
        }
        if animate && tracking && activity == .rest {
            let p=convert(window.mouseLocationOutsideOfEventStream,from:nil)
            dx += (CGFloat(tanh((p.x-bounds.midX)/140))-dx)*0.095
            dy += (CGFloat(tanh((p.y-bounds.midY)/140))-dy)*0.095
        } else { dx*=0.84; dy*=0.84 }
        model.pose(animate ? CGFloat(now-started):2,dx,dy,CGFloat(now-lastTap),
                   reaction:reaction,progress:CGFloat(fraction),stride:stride,walk:walk,
                   sleep:activity == .nap ? transition:0, play:activity == .play ? transition:0,
                   ballTime:elapsed*1.25)
        needsDisplay=true
    }
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    override func mouseDown(with event:NSEvent) {
        moved=false
        if resident || dragAlways,let window=window {
            let point=NSEvent.mouseLocation
            origin=NSPoint(x:point.x-window.frame.minX,y:point.y-window.frame.minY)
            rest(6)
        }
    }
    override func mouseDragged(with event:NSEvent) {
        guard let origin=origin,let window=window else {return}
        let p=NSEvent.mouseLocation
        guard let area=(NSScreen.screens.first(where:{$0.frame.contains(p)}) ?? window.screen)?.visibleFrame else {return}
        moved=true
        window.setFrameOrigin(NSPoint(x:max(area.minX,min(area.maxX-bounds.width,p.x-origin.x)),
                                      y:max(area.minY,min(area.maxY-bounds.height,p.y-origin.y))))
        onMove?()
    }
    override func mouseUp(with event:NSEvent) {
        origin=nil
        if !moved && animate {lastTap=CACurrentMediaTime()}
        if resident {rest(10)}
        if !moved { if event.clickCount >= 2, let d=onDoubleClick {d()} else if event.clickCount == 1 {onClick?()} }
    }
    deinit { ticker?.invalidate() }
}
