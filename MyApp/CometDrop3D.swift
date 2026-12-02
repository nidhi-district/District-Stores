import SwiftUI
import SceneKit
import UIKit

private typealias C = CometPalette

// MARK: - GLB loading

/// Reads the supplied binary glTF box models (CometModels/*.glb) straight into SceneKit, which has no glTF importer.
/// Covers what these files use: triangle meshes with POSITION / NORMAL / TEXCOORD_0, embedded JPEG base-colour
/// textures, base-colour factors and metallic-roughness factors, node transforms.
enum CometGLB {
    enum Failure: Error { case missing(String), notGLB, malformed(String) }

    /// Edition id → model file (without extension). Captain America (the seventh box) isn't part of the drop.
    static let models: [String: String] = [
        "doom": "doctor-doom-box", "blackpanther": "black-panther-box", "loki": "loki-box",
        "thor": "thor-box", "magneto": "magneto-box", "fantasticfour": "fantastic-four-box",
    ]

    /// Box bounds in model units (all six share them): x ±0.596, y 0…2.006, z ±0.391; the art faces +z.
    static let size = SIMD3<Float>(1.192, 2.006, 0.782)

    private struct GLTF: Decodable {
        struct Accessor: Decodable { let bufferView: Int; let byteOffset: Int?; let componentType: Int; let count: Int; let type: String }
        struct BufferView: Decodable { let byteOffset: Int?; let byteLength: Int; let byteStride: Int? }
        struct Primitive: Decodable { let attributes: [String: Int]; let indices: Int?; let material: Int? }
        struct Mesh: Decodable { let name: String?; let primitives: [Primitive] }
        struct Node: Decodable {
            let name: String?; let mesh: Int?; let children: [Int]?
            let translation: [Float]?; let rotation: [Float]?; let scale: [Float]?
        }
        struct TextureRef: Decodable { let index: Int }
        struct PBR: Decodable {
            let baseColorFactor: [Float]?; let baseColorTexture: TextureRef?
            let metallicFactor: Float?; let roughnessFactor: Float?
        }
        struct Material: Decodable { let name: String?; let pbrMetallicRoughness: PBR? }
        struct Texture: Decodable { let source: Int? }
        struct Image: Decodable { let bufferView: Int? }
        struct Scene: Decodable { let nodes: [Int] }
        let accessors: [Accessor]
        let bufferViews: [BufferView]
        let meshes: [Mesh]
        let nodes: [Node]
        let materials: [Material]?
        let textures: [Texture]?
        let images: [Image]?
        let scenes: [Scene]?
        let scene: Int?
    }

    static func load(_ resource: String) throws -> SCNNode {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "glb") else { throw Failure.missing(resource) }
        return try parse(Data(contentsOf: url))
    }

    static func parse(_ data: Data) throws -> SCNNode {
        let bytes = [UInt8](data)
        func u32(_ o: Int) -> Int { Int(bytes[o]) | Int(bytes[o + 1]) << 8 | Int(bytes[o + 2]) << 16 | Int(bytes[o + 3]) << 24 }
        guard bytes.count > 28, bytes[0] == 0x67, bytes[1] == 0x6C, bytes[2] == 0x54, bytes[3] == 0x46 else { throw Failure.notGLB }
        let jsonLength = u32(12)
        let gltf = try JSONDecoder().decode(GLTF.self, from: Data(bytes[20..<(20 + jsonLength)]))
        let binHeader = 20 + jsonLength
        guard bytes.count >= binHeader + 8 else { throw Failure.malformed("no BIN chunk") }
        let bin = Data(bytes[(binHeader + 8)..<(binHeader + 8 + u32(binHeader))])

        func viewData(_ index: Int) -> Data {
            let v = gltf.bufferViews[index]
            let start = v.byteOffset ?? 0
            return bin.subdata(in: start..<(start + v.byteLength))
        }

        func components(_ type: String) -> Int { ["SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4][type] ?? 1 }
        func componentSize(_ t: Int) -> Int { [5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4][t] ?? 4 }

        func source(_ accessorIndex: Int, _ semantic: SCNGeometrySource.Semantic) -> SCNGeometrySource {
            let a = gltf.accessors[accessorIndex]
            let n = components(a.type), size = componentSize(a.componentType)
            let stride = gltf.bufferViews[a.bufferView].byteStride ?? n * size
            return SCNGeometrySource(data: viewData(a.bufferView), semantic: semantic, vectorCount: a.count,
                                     usesFloatComponents: a.componentType == 5126, componentsPerVector: n,
                                     bytesPerComponent: size, dataOffset: a.byteOffset ?? 0, dataStride: stride)
        }

        func element(_ accessorIndex: Int) -> SCNGeometryElement {
            let a = gltf.accessors[accessorIndex]
            let size = componentSize(a.componentType)
            let start = a.byteOffset ?? 0
            var raw = viewData(a.bufferView).subdata(in: start..<(start + a.count * size))
            var bytesPerIndex = size
            if size == 1 { // SceneKit wants 16- or 32-bit indices.
                raw = Data(raw.flatMap { [$0, 0] })
                bytesPerIndex = 2
            }
            return SCNGeometryElement(data: raw, primitiveType: .triangles, primitiveCount: a.count / 3, bytesPerIndex: bytesPerIndex)
        }

        var images: [Int: UIImage] = [:]
        func image(forTexture t: Int) -> UIImage? {
            guard let src = gltf.textures?[t].source else { return nil }
            if let cached = images[src] { return cached }
            guard let view = gltf.images?[src].bufferView, let img = UIImage(data: viewData(view)) else { return nil }
            images[src] = img
            return img
        }

        func material(_ index: Int?) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            guard let index, let spec = gltf.materials?[index] else { return m }
            m.name = spec.name
            let pbr = spec.pbrMetallicRoughness
            if let t = pbr?.baseColorTexture, let img = image(forTexture: t.index) {
                m.diffuse.contents = img
                m.diffuse.mipFilter = .linear
                m.diffuse.maxAnisotropy = 4
            } else if let f = pbr?.baseColorFactor, f.count >= 3 {
                m.diffuse.contents = UIColor(linearRed: f[0], green: f[1], blue: f[2])
            }
            m.metalness.contents = NSNumber(value: pbr?.metallicFactor ?? 1)
            m.roughness.contents = NSNumber(value: pbr?.roughnessFactor ?? 1)
            return m
        }

        func node(_ index: Int) -> SCNNode {
            let spec = gltf.nodes[index]
            let n = SCNNode()
            n.name = spec.name
            if let t = spec.translation, t.count == 3 { n.simdPosition = SIMD3(t[0], t[1], t[2]) }
            if let r = spec.rotation, r.count == 4 { n.simdOrientation = simd_quatf(ix: r[0], iy: r[1], iz: r[2], r: r[3]) }
            if let s = spec.scale, s.count == 3 { n.simdScale = SIMD3(s[0], s[1], s[2]) }
            if let meshIndex = spec.mesh {
                for p in gltf.meshes[meshIndex].primitives {
                    var sources: [SCNGeometrySource] = []
                    if let i = p.attributes["POSITION"] { sources.append(source(i, .vertex)) }
                    if let i = p.attributes["NORMAL"] { sources.append(source(i, .normal)) }
                    if let i = p.attributes["TEXCOORD_0"] { sources.append(source(i, .texcoord)) }
                    guard let indices = p.indices else { continue }
                    let geometry = SCNGeometry(sources: sources, elements: [element(indices)])
                    let mat = material(p.material)
                    geometry.materials = [mat]
                    let part = SCNNode(geometry: geometry)
                    part.name = mat.name
                    n.addChildNode(part)
                }
            }
            spec.children?.forEach { n.addChildNode(node($0)) }
            return n
        }

        let root = SCNNode()
        let roots = gltf.scenes?[gltf.scene ?? 0].nodes ?? Array(gltf.nodes.indices)
        roots.forEach { root.addChildNode(node($0)) }
        return root
    }
}

private extension UIColor {
    /// glTF colour factors are linear; SceneKit reads UIColor as sRGB.
    convenience init(linearRed r: Float, green g: Float, blue b: Float) {
        func srgb(_ c: Float) -> CGFloat { CGFloat(c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1 / 2.4) - 0.055) }
        self.init(red: srgb(r), green: srgb(g), blue: srgb(b), alpha: 1)
    }
}

/// Parses each model once, off the main thread, and hands out deep copies (own geometry and materials), so one scene
/// can recolour or hide parts of a box without touching another's.
@MainActor
final class CometModelLibrary {
    static let shared = CometModelLibrary()
    private var cache: [String: SCNNode] = [:]

    func box(for edition: String) async -> SCNNode? {
        guard let file = CometGLB.models[edition] else { return nil }
        if cache[file] == nil {
            let parsed = await Task.detached(priority: .userInitiated) { try? CometGLB.load(file) }.value
            cache[file] = parsed
        }
        return cache[file].map(Self.deepCopy)
    }

    private static func deepCopy(_ node: SCNNode) -> SCNNode {
        let copy = node.clone()
        copy.enumerateHierarchy { n, _ in
            guard let g = n.geometry?.copy() as? SCNGeometry else { return }
            g.materials = g.materials.map { $0.copy() as! SCNMaterial }
            n.geometry = g
        }
        return copy
    }
}

// MARK: - Shared stage pieces

private enum Stage {
    static let ink = UIColor(red: 0.024, green: 0.024, blue: 0.031, alpha: 1)
    static let warm = UIColor(red: 1, green: 0.95, blue: 0.88, alpha: 1)
    static let graphite = UIColor(red: 0.10, green: 0.10, blue: 0.115, alpha: 1)

    static func floor() -> SCNNode {
        let f = SCNFloor()
        f.reflectivity = 0.16
        f.reflectionFalloffEnd = 2.2
        f.reflectionResolutionScaleFactor = 0.5
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(white: 0.035, alpha: 1)
        m.roughness.contents = NSNumber(value: 0.45)
        m.metalness.contents = NSNumber(value: 0.0)
        f.materials = [m]
        return SCNNode(geometry: f)
    }

    /// The visible shaft of light: an additive cone, bright at the lamp and gone by the floor.
    static func beam(height: CGFloat, top: CGFloat, bottom: CGFloat, strength: CGFloat) -> SCNNode {
        let cone = SCNCone(topRadius: top, bottomRadius: bottom, height: height)
        cone.radialSegmentCount = 48
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = verticalFade(strength: strength)
        m.blendMode = .add
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        cone.materials = [m]
        let n = SCNNode(geometry: cone)
        n.position = SCNVector3(0, Float(height / 2), 0)
        n.renderingOrder = 10
        n.castsShadow = false
        return n
    }

    /// A soft pool of light on the floor.
    static func pool(radius: CGFloat, strength: CGFloat) -> SCNNode {
        let plane = SCNPlane(width: radius * 2, height: radius * 2)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = radialGlow(strength: strength)
        m.blendMode = .add
        m.writesToDepthBuffer = false
        plane.materials = [m]
        let n = SCNNode(geometry: plane)
        n.eulerAngles.x = -.pi / 2
        n.position.y = 0.003
        n.castsShadow = false
        return n
    }

    static func dust(in box: SCNVector3, at position: SCNVector3) -> SCNNode {
        let p = SCNParticleSystem()
        p.birthRate = 16
        p.particleLifeSpan = 8
        p.particleLifeSpanVariation = 3
        p.warmupDuration = 8
        p.emitterShape = SCNBox(width: CGFloat(box.x), height: CGFloat(box.y), length: CGFloat(box.z), chamferRadius: 0)
        p.birthLocation = .volume
        p.particleSize = 0.02
        p.particleSizeVariation = 0.012
        p.particleColor = UIColor(white: 1, alpha: 0.55)
        p.particleColorVariation = SCNVector4(0, 0, 0, 0.4)
        p.particleImage = radialGlow(strength: 1)
        p.blendMode = .additive
        p.particleVelocity = 0.05
        p.particleVelocityVariation = 0.04
        p.spreadingAngle = 180
        p.isAffectedByGravity = false
        p.isLightingEnabled = false
        let n = SCNNode()
        n.position = position
        n.addParticleSystem(p)
        return n
    }

    static func spot(intensity: CGFloat, inner: CGFloat, outer: CGFloat, shadows: Bool) -> SCNLight {
        let l = SCNLight()
        l.type = .spot
        l.intensity = intensity
        l.color = warm
        l.spotInnerAngle = inner
        l.spotOuterAngle = outer
        l.castsShadow = shadows
        l.shadowRadius = 8
        l.shadowSampleCount = 8
        l.shadowColor = UIColor(white: 0, alpha: 0.75)
        l.shadowMapSize = CGSize(width: 1024, height: 1024)
        return l
    }

    static func camera(fov: CGFloat) -> SCNNode {
        let c = SCNCamera()
        c.fieldOfView = fov
        c.zNear = 0.1
        c.zFar = 60
        c.wantsHDR = true
        c.bloomIntensity = 0.55
        c.bloomThreshold = 0.9
        c.bloomBlurRadius = 10
        c.vignettingIntensity = 0.9
        c.vignettingPower = 0.6
        c.wantsExposureAdaptation = false
        let n = SCNNode()
        n.camera = c
        return n
    }

    private static func verticalFade(strength: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 4, height: 256)).image { ctx in
            let colors = [UIColor(white: 1, alpha: 0.55 * strength).cgColor, UIColor(white: 1, alpha: 0.12 * strength).cgColor,
                          UIColor(white: 1, alpha: 0).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.45, 1])!
            // Drawn bottom-up: SCNCone puts v = 0 at its base, and the light should be strongest at the lamp.
            ctx.cgContext.drawLinearGradient(g, start: CGPoint(x: 0, y: 256), end: .zero, options: [])
        }
    }

    private static func radialGlow(strength: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128)).image { ctx in
            let colors = [UIColor(white: 1, alpha: 0.9 * strength).cgColor, UIColor(white: 1, alpha: 0.25 * strength).cgColor,
                          UIColor(white: 1, alpha: 0).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.35, 1])!
            ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0,
                                             endCenter: CGPoint(x: 64, y: 64), endRadius: 64, options: [])
        }
    }

    /// The sealed side of a box: a paper band down the middle with a seal, and the box's number. Generic by design.
    static func sealDecal(number: Int) -> UIImage {
        let size = CGSize(width: 512, height: 862)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let band = CGRect(x: size.width / 2 - 22, y: 0, width: 44, height: size.height)
            cg.setFillColor(UIColor(red: 0.85, green: 0.80, blue: 0.71, alpha: 1).cgColor)
            cg.fill(band)
            cg.setFillColor(UIColor(red: 0.80, green: 0.74, blue: 0.64, alpha: 1).cgColor)
            cg.fillEllipse(in: CGRect(x: size.width / 2 - 46, y: 150, width: 92, height: 92))
            cg.setStrokeColor(UIColor(white: 0, alpha: 0.25).cgColor)
            cg.setLineWidth(4)
            cg.strokeEllipse(in: CGRect(x: size.width / 2 - 34, y: 162, width: 68, height: 68))
            let text = String(format: "%02d", number) as NSString
            text.draw(at: CGPoint(x: 44, y: size.height - 150), withAttributes: [
                .font: UIFont(name: "BeVietnamPro-SemiBold", size: 84) ?? .systemFont(ofSize: 84, weight: .semibold),
                .foregroundColor: UIColor(red: 0.93, green: 0.89, blue: 0.83, alpha: 0.9),
            ])
        }
    }
}

// MARK: - Hero: the Vault

/// The landing's opening shot: the six boxes floating on a slow ring under one beam of light, coming up out of the
/// dark. Drag to turn the ring. Still under Reduce Motion.
struct CometVaultHero: UIViewRepresentable {
    let editions: [CometEdition]
    var active: Bool
    var reduceMotion: Bool

    func makeCoordinator() -> CometHeroScene { CometHeroScene(editions: editions, reduceMotion: reduceMotion) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.camera
        view.backgroundColor = Stage.ink
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.isAccessibilityElement = false
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(CometHeroScene.pan(_:)))
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        context.coordinator.start()
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.isPlaying = active
    }
}

@MainActor
final class CometHeroScene: NSObject, UIGestureRecognizerDelegate {
    let scene = SCNScene()
    let camera = Stage.camera(fov: 30)
    private let ring = SCNNode()
    private let key = SCNNode()
    private let beam: SCNNode
    private let editions: [CometEdition]
    private let reduceMotion: Bool
    private static let spinKey = "spin"

    init(editions: [CometEdition], reduceMotion: Bool) {
        self.editions = editions
        self.reduceMotion = reduceMotion
        self.beam = Stage.beam(height: 9, top: 0.18, bottom: 2.6, strength: 0.5)
        super.init()
        build()
    }

    private func build() {
        scene.background.contents = Stage.ink
        scene.fogColor = Stage.ink
        scene.fogStartDistance = 10
        scene.fogEndDistance = 17
        scene.fogDensityExponent = 1.4

        scene.rootNode.addChildNode(Stage.floor())
        scene.rootNode.addChildNode(Stage.pool(radius: 2.4, strength: 0.14))
        scene.rootNode.addChildNode(beam)
        if !reduceMotion {
            scene.rootNode.addChildNode(Stage.dust(in: SCNVector3(4.5, 6, 4.5), at: SCNVector3(0, 3, 0)))
        }

        key.light = Stage.spot(intensity: 0, inner: 14, outer: 46, shadows: true)
        key.position = SCNVector3(0, 8.5, 1.2)
        key.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(key)

        let rim = SCNNode()
        rim.light = SCNLight()
        rim.light?.type = .directional
        rim.light?.intensity = 380
        rim.light?.color = UIColor(red: 0.78, green: 0.82, blue: 1, alpha: 1)
        rim.position = SCNVector3(0, 3, -6)
        rim.look(at: SCNVector3(0, 1, 0))
        scene.rootNode.addChildNode(rim)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 70
        scene.rootNode.addChildNode(fill)

        scene.rootNode.addChildNode(ring)

        camera.position = SCNVector3(0, 2.9, reduceMotion ? 11 : 14.5)
        camera.look(at: SCNVector3(0, 0.95, 0))
        scene.rootNode.addChildNode(camera)
    }

    /// Loads the boxes and runs the opening: the lamp comes up and the camera eases in (1.6s, never blocking).
    func start() {
        Task { @MainActor in
            let radius: Float = 1.95
            for (i, edition) in editions.enumerated() {
                guard let model = await CometModelLibrary.shared.box(for: edition.id) else { continue }
                let holder = SCNNode()
                let angle = Float(i) / Float(editions.count) * 2 * .pi
                holder.position = SCNVector3(sin(angle) * radius, 0.32, cos(angle) * radius)
                holder.eulerAngles.y = angle
                model.scale = SCNVector3(0.62, 0.62, 0.62)
                model.enumerateHierarchy { n, _ in n.castsShadow = true }
                holder.addChildNode(model)
                if !reduceMotion { float(holder, delay: Double(i) * 0.4) }
                ring.addChildNode(holder)
            }
            if !reduceMotion { spin() }
            SCNTransaction.begin()
            SCNTransaction.animationDuration = reduceMotion ? 0 : 1.6
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
            key.light?.intensity = 1700
            camera.position = SCNVector3(0, 2.9, 11)
            camera.look(at: SCNVector3(0, 0.95, 0))
            SCNTransaction.commit()
        }
    }

    /// A slow bob, so the boxes hang in the light. (Synchronous so `runAction` isn't its async overload.)
    private func float(_ node: SCNNode, delay: Double) {
        let bob = SCNAction.sequence([.moveBy(x: 0, y: 0.08, z: 0, duration: 2.4), .moveBy(x: 0, y: -0.08, z: 0, duration: 2.4)])
        bob.timingMode = .easeInEaseOut
        node.runAction(.sequence([.wait(duration: delay), .repeatForever(bob)]), forKey: "bob")
    }

    private func spin() {
        ring.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 48)), forKey: Self.spinKey)
    }

    @objc func pan(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began:
            ring.removeAction(forKey: Self.spinKey)
        case .changed:
            ring.eulerAngles.y += Float(g.translation(in: g.view).x) * 0.008
            g.setTranslation(.zero, in: g.view)
        default:
            let v = Float(g.velocity(in: g.view).x) * 0.0016
            ring.runAction(.rotateBy(x: 0, y: CGFloat(v), z: 0, duration: 0.8)) { [weak self] in
                Task { @MainActor in if self?.reduceMotion == false { self?.spin() } }
            }
        }
    }

    /// Only horizontal drags turn the ring; vertical ones keep scrolling the page.
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer else { return true }
        let v = pan.velocity(in: pan.view)
        return abs(v.x) > abs(v.y) * 1.2
    }
}

// MARK: - Collection: the reveal stage

/// "Explore the collection" in 3D: six boxes on a two-tier stage, all turned away and the same matte graphite, spines
/// hidden, so nothing gives a pair away. Opening one lifts it, turns it to face you and puts its own light on it.
/// Tapping a box here, or its button under the stage, does the same; the buttons are the accessible way in.
struct CometVaultStage: UIViewRepresentable {
    let editions: [CometEdition]
    var revealed: Set<String>
    var focused: String?
    var active: Bool
    var reduceMotion: Bool
    var onTap: (String) -> Void

    func makeCoordinator() -> CometStageScene { CometStageScene(editions: editions, reduceMotion: reduceMotion) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.camera
        view.backgroundColor = Stage.ink
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.isAccessibilityElement = false
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(CometStageScene.tap(_:))))
        context.coordinator.onTap = onTap
        context.coordinator.load(revealed: revealed, focused: focused)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.isPlaying = active
        context.coordinator.onTap = onTap
        context.coordinator.apply(revealed: revealed, focused: focused)
    }
}

@MainActor
final class CometStageScene: NSObject {
    let scene = SCNScene()
    let camera = Stage.camera(fov: 34)
    var onTap: (String) -> Void = { _ in }
    private let editions: [CometEdition]
    private let reduceMotion: Bool
    private var boxes: [String: Box] = [:]
    private var shown: Set<String> = []
    private var lit: String?
    private var pending: (Set<String>, String?)?

    private struct Box {
        let holder: SCNNode
        let model: SCNNode
        let lamp: SCNNode
        let decal: SCNNode
        let home: SCNVector3
        let colour: Any?
        let print: SCNMaterial?
        let spine: SCNNode?
    }

    init(editions: [CometEdition], reduceMotion: Bool) {
        self.editions = editions
        self.reduceMotion = reduceMotion
        super.init()
        scene.background.contents = Stage.ink
        scene.fogColor = Stage.ink
        scene.fogStartDistance = 9
        scene.fogEndDistance = 18
        scene.rootNode.addChildNode(Stage.floor())

        // A low plinth lifts the back row so every box is in view.
        let plinth = SCNBox(width: 4.6, height: 0.62, length: 1.5, chamferRadius: 0.02)
        let pm = SCNMaterial()
        pm.lightingModel = .physicallyBased
        pm.diffuse.contents = UIColor(white: 0.05, alpha: 1)
        pm.roughness.contents = NSNumber(value: 0.7)
        plinth.materials = [pm]
        let plinthNode = SCNNode(geometry: plinth)
        plinthNode.position = SCNVector3(0, 0.31, -1.15)
        scene.rootNode.addChildNode(plinthNode)

        let overhead = SCNNode()
        overhead.light = Stage.spot(intensity: 520, inner: 30, outer: 80, shadows: true)
        overhead.position = SCNVector3(0, 7, 2.5)
        overhead.look(at: SCNVector3(0, 0, -0.4))
        scene.rootNode.addChildNode(overhead)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 45
        scene.rootNode.addChildNode(ambient)

        camera.position = SCNVector3(0, 3.1, 8.2)
        camera.look(at: SCNVector3(0, 1.0, -0.5))
        scene.rootNode.addChildNode(camera)
    }

    func load(revealed: Set<String>, focused: String?) {
        pending = (revealed, focused)
        Task { @MainActor in
            for (i, edition) in editions.enumerated() {
                guard let model = await CometModelLibrary.shared.box(for: edition.id) else { continue }
                let row = i / 3, col = i % 3
                let home = SCNVector3(Float(col - 1) * 1.42, row == 0 ? 0 : 0.62, row == 0 ? 0.85 : -1.15)
                let holder = SCNNode()
                holder.name = "box:\(edition.id)"
                holder.position = home
                model.scale = SCNVector3(0.7, 0.7, 0.7)
                model.enumerateHierarchy { n, _ in n.castsShadow = true }
                holder.addChildNode(model)

                // Each part is a child named after its glTF material (…-front, …-spine, …-print).
                var print: SCNMaterial?, spine: SCNNode?
                model.enumerateHierarchy { n, _ in
                    guard let name = n.name else { return }
                    if name.hasSuffix("-print") { print = n.geometry?.firstMaterial }
                    if name.hasSuffix("-spine") { spine = n }
                }

                let plane = SCNPlane(width: CGFloat(CometGLB.size.x), height: CGFloat(CometGLB.size.y))
                let dm = SCNMaterial()
                dm.lightingModel = .physicallyBased
                dm.diffuse.contents = Stage.sealDecal(number: i + 1)
                dm.roughness.contents = NSNumber(value: 0.65)
                dm.writesToDepthBuffer = true
                plane.materials = [dm]
                let decal = SCNNode(geometry: plane)
                decal.position = SCNVector3(0, CometGLB.size.y / 2, -CometGLB.size.z / 2 - 0.003)
                decal.eulerAngles.y = .pi
                model.addChildNode(decal)

                let lamp = SCNNode()
                lamp.light = Stage.spot(intensity: 0, inner: 14, outer: 34, shadows: false)
                lamp.position = SCNVector3(0, 4.2, 1.6)
                lamp.look(at: SCNVector3(0, 0.8, 0))
                holder.addChildNode(lamp)

                let box = Box(holder: holder, model: model, lamp: lamp, decal: decal, home: home,
                              colour: print?.diffuse.contents, print: print, spine: spine)
                boxes[edition.id] = box
                seal(box)
                scene.rootNode.addChildNode(holder)
            }
            if let (r, f) = pending { apply(revealed: r, focused: f, animated: false) }
        }
    }

    private func seal(_ box: Box) {
        box.model.eulerAngles.y = .pi
        box.print?.diffuse.contents = Stage.graphite
        box.spine?.isHidden = true
        box.decal.opacity = 1
    }

    func apply(revealed: Set<String>, focused: String?, animated: Bool = true) {
        pending = (revealed, focused)
        guard !boxes.isEmpty else { return }
        for id in revealed.subtracting(shown) {
            guard let box = boxes[id] else { continue }
            open(box, delay: 0, animated: animated)
        }
        shown = revealed.intersection(Set(boxes.keys))
        if lit != focused {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.6 : 0
            for (id, box) in boxes {
                let on = id == focused, open = shown.contains(id)
                box.lamp.light?.intensity = on ? 2400 : (open ? 500 : 0)
                box.holder.position.y = box.home.y + (on ? 0.14 : 0)
            }
            SCNTransaction.commit()
            lit = focused
        }
    }

    private func open(_ box: Box, delay: Double, animated: Bool) {
        let turn = animated && !reduceMotion
        box.spine?.isHidden = false
        SCNTransaction.begin()
        SCNTransaction.animationDuration = turn ? 1.0 : (animated ? 0.25 : 0)
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.3, 0, 0.2, 1)
        box.model.eulerAngles.y = turn ? 2 * .pi : 0
        box.print?.diffuse.contents = box.colour
        box.decal.opacity = 0
        SCNTransaction.completionBlock = { [model = box.model] in
            Task { @MainActor in model.eulerAngles.y = 0 }
        }
        SCNTransaction.commit()
        if turn {
            // A small lift as it turns.
            let up = SCNAction.moveBy(x: 0, y: 0.22, z: 0, duration: 0.45)
            up.timingMode = .easeOut
            let down = SCNAction.moveBy(x: 0, y: -0.22, z: 0, duration: 0.55)
            down.timingMode = .easeInEaseOut
            box.model.runAction(.sequence([up, down]))
        }
    }

    @objc func tap(_ g: UITapGestureRecognizer) {
        guard let view = g.view as? SCNView else { return }
        let hits = view.hitTest(g.location(in: view), options: [.searchMode: SCNHitTestSearchMode.closest.rawValue])
        var node = hits.first?.node
        while let n = node {
            if let name = n.name, name.hasPrefix("box:") {
                onTap(String(name.dropFirst(4)))
                return
            }
            node = n.parent
        }
    }
}

// MARK: - On screen

extension View {
    /// Reports whether any of the view is inside its scroll view's visible area, so 3D scenes pause off screen.
    func cometOnScreen(_ visible: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { proxy in
            let frame = proxy.frame(in: .scrollView)
            let height = proxy.bounds(of: .scrollView)?.height ?? 1_000
            return frame.maxY > -40 && frame.minY < height + 40
        } action: { visible.wrappedValue = $0 }
    }
}

// MARK: - The shelf

/// Six boxes standing spine-out on a shelf in the dark. The selected one slides forward off the shelf, turns to show
/// its front and hangs there, levitating under its own light; the gap it left stays on the shelf.
struct CometShelfScene: UIViewRepresentable {
    let editions: [CometEdition]
    /// Index of the box out of the shelf, if any.
    var selected: Int?
    var active: Bool
    var reduceMotion: Bool
    var onTap: (Int) -> Void

    func makeCoordinator() -> CometShelfStage { CometShelfStage(editions: editions, reduceMotion: reduceMotion) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.camera
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.isAccessibilityElement = false
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(CometShelfStage.tap(_:))))
        context.coordinator.onTap = onTap
        context.coordinator.load(selected: selected)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.isPlaying = active
        context.coordinator.onTap = onTap
        context.coordinator.select(selected)
    }
}

@MainActor
final class CometShelfStage: NSObject {
    let scene = SCNScene()
    let camera = Stage.camera(fov: 30)
    var onTap: (Int) -> Void = { _ in }
    private let editions: [CometEdition]
    private let reduceMotion: Bool
    private var holders: [SCNNode] = []
    private var lamps: [SCNNode] = []
    private var current: Int?
    private var wanted: Int?
    private static let scale: Float = 0.72
    private static var spacing: Float { CometGLB.size.z * scale + 0.07 }

    init(editions: [CometEdition], reduceMotion: Bool) {
        self.editions = editions
        self.reduceMotion = reduceMotion
        super.init()
        scene.background.contents = UIColor.clear

        let plank = SCNBox(width: 4.9, height: 0.07, length: 0.95, chamferRadius: 0.01)
        let pm = SCNMaterial()
        pm.lightingModel = .physicallyBased
        pm.diffuse.contents = UIColor(white: 0.07, alpha: 1)
        pm.roughness.contents = NSNumber(value: 0.35)
        pm.metalness.contents = NSNumber(value: 0.2)
        plank.materials = [pm]
        let plankNode = SCNNode(geometry: plank)
        plankNode.position = SCNVector3(0, -0.035, 0)
        scene.rootNode.addChildNode(plankNode)

        let key = SCNNode()
        key.light = Stage.spot(intensity: 700, inner: 30, outer: 70, shadows: true)
        key.position = SCNVector3(0.5, 6, 5)
        key.look(at: SCNVector3(0, 0.6, 0))
        scene.rootNode.addChildNode(key)

        let rim = SCNNode()
        rim.light = SCNLight()
        rim.light?.type = .directional
        rim.light?.intensity = 420
        rim.light?.color = UIColor(red: 0.8, green: 0.85, blue: 1, alpha: 1)
        rim.position = SCNVector3(-2, 3, -5)
        rim.look(at: SCNVector3(0, 0.8, 0))
        scene.rootNode.addChildNode(rim)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 55
        scene.rootNode.addChildNode(ambient)

        camera.camera?.vignettingIntensity = 0
        camera.camera?.bloomIntensity = 0.12
        camera.camera?.bloomThreshold = 1.2
        camera.position = SCNVector3(0, 1.35, 8.2)
        camera.look(at: SCNVector3(0, 0.85, 0.4))
        scene.rootNode.addChildNode(camera)
    }

    private func slot(_ i: Int) -> SCNVector3 {
        SCNVector3((Float(i) - Float(editions.count - 1) / 2) * Self.spacing, 0, 0)
    }

    func load(selected: Int?) {
        wanted = selected
        Task { @MainActor in
            for (i, edition) in editions.enumerated() {
                let holder = SCNNode()
                holder.name = "shelf:\(i)"
                holder.position = slot(i)
                holder.eulerAngles.y = .pi / 2   // spine (the model's −x face) toward the camera
                scene.rootNode.addChildNode(holder)
                holders.append(holder)

                let lamp = SCNNode()
                lamp.light = Stage.spot(intensity: 0, inner: 16, outer: 38, shadows: false)
                lamp.position = SCNVector3(1.2, 4.2, 5.2)
                lamp.look(at: SCNVector3(0, 1.3, 2.3))
                scene.rootNode.addChildNode(lamp)
                lamps.append(lamp)

                if let model = await CometModelLibrary.shared.box(for: edition.id) {
                    model.scale = SCNVector3(Self.scale, Self.scale, Self.scale)
                    model.enumerateHierarchy { n, _ in n.castsShadow = true }
                    holder.addChildNode(model)
                }
            }
            apply(wanted, animated: false)
        }
    }

    func select(_ index: Int?) {
        wanted = index
        guard !holders.isEmpty, index != current else { return }
        apply(index, animated: true)
    }

    private func apply(_ index: Int?, animated: Bool) {
        let previous = current
        current = index
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? (reduceMotion ? 0.25 : 0.95) : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.15, 1)
        for (i, holder) in holders.enumerated() {
            if i == index {
                holder.position = SCNVector3(0, 0.62, 2.3)
                holder.eulerAngles.y = -0.28   // front to camera, a touch of spine showing
                lamps[i].light?.intensity = 650
            } else {
                holder.position = slot(i)
                holder.eulerAngles.y = .pi / 2
                lamps[i].light?.intensity = 0
            }
        }
        SCNTransaction.commit()
        if let previous, previous != index, previous < holders.count, let model = holders[previous].childNodes.first {
            model.removeAction(forKey: "levitate")
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.6 : 0
            model.position = SCNVector3(0, 0, 0)
            model.eulerAngles.y = 0
            SCNTransaction.commit()
        }
        if let index, index < holders.count, !reduceMotion, let model = holders[index].childNodes.first {
            levitate(model)
        }
    }

    /// The hover: a slow bob and sway. (Synchronous, so `runAction` isn't its async overload.)
    private func levitate(_ node: SCNNode) {
        node.position.y = 0
        node.eulerAngles.y = 0
        let bob = SCNAction.sequence([.moveBy(x: 0, y: 0.09, z: 0, duration: 1.8), .moveBy(x: 0, y: -0.09, z: 0, duration: 1.8)])
        bob.timingMode = .easeInEaseOut
        let sway = SCNAction.sequence([.rotateBy(x: 0, y: 0.14, z: 0, duration: 2.6), .rotateBy(x: 0, y: -0.14, z: 0, duration: 2.6)])
        sway.timingMode = .easeInEaseOut
        node.runAction(.sequence([.wait(duration: 0.8), .repeatForever(.group([bob, sway]))]), forKey: "levitate")
    }

    @objc func tap(_ g: UITapGestureRecognizer) {
        guard let view = g.view as? SCNView else { return }
        var node = view.hitTest(g.location(in: view), options: [.searchMode: SCNHitTestSearchMode.closest.rawValue]).first?.node
        while let n = node {
            if let name = n.name, name.hasPrefix("shelf:"), let i = Int(name.dropFirst(6)) {
                onTap(i)
                return
            }
            node = n.parent
        }
    }
}

// MARK: - Levitating boxes (end of scroll)

/// Three boxes hanging in the air over a green-lit floor, as in the design's end-of-scroll frame. The first time the
/// section comes on screen they rise into place one after another, then keep drifting. Still under Reduce Motion.
struct CometLevitateScene: UIViewRepresentable {
    var active: Bool
    var reduceMotion: Bool

    func makeCoordinator() -> CometLevitateStage { CometLevitateStage(reduceMotion: reduceMotion) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.camera
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isAccessibilityElement = false
        view.isUserInteractionEnabled = false
        context.coordinator.load()
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.isPlaying = active
        if active { context.coordinator.enter() }
    }
}

@MainActor
final class CometLevitateStage: NSObject {
    let scene = SCNScene()
    let camera = Stage.camera(fov: 32)
    private let reduceMotion: Bool
    private var boxes: [(node: SCNNode, rest: SCNVector3)] = []
    private var entered = false
    private var wantsEnter = false

    /// Edition, resting position, and tilt (x, y, z in radians), after the design's frame.
    private static let layout: [(String, SCNVector3, SCNVector3)] = [
        ("doom", SCNVector3(-1.05, 2.55, 0), SCNVector3(0.12, 0.42, 0.42)),
        ("magneto", SCNVector3(1.1, 2.35, -0.3), SCNVector3(0.1, -0.5, -0.32)),
        ("thor", SCNVector3(-0.05, 0.55, 0.6), SCNVector3(0.05, 0.3, 0.1)),
    ]

    init(reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        super.init()
        scene.background.contents = UIColor.clear

        let key = SCNNode()
        key.light = Stage.spot(intensity: 520, inner: 30, outer: 75, shadows: false)
        key.position = SCNVector3(0.8, 6.5, 5)
        key.look(at: SCNVector3(0, 1.6, 0))
        scene.rootNode.addChildNode(key)

        let green = SCNNode()
        green.light = SCNLight()
        green.light?.type = .omni
        green.light?.intensity = 120
        green.light?.color = UIColor(red: 0.35, green: 0.95, blue: 0.4, alpha: 1)
        green.position = SCNVector3(0, -0.6, 1.5)
        scene.rootNode.addChildNode(green)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 60
        scene.rootNode.addChildNode(ambient)

        camera.camera?.wantsHDR = false
        camera.position = SCNVector3(0, 1.75, 8.4)
        camera.look(at: SCNVector3(0, 1.6, 0))
        scene.rootNode.addChildNode(camera)
    }

    func load() {
        Task { @MainActor in
            for (edition, rest, tilt) in Self.layout {
                guard let model = await CometModelLibrary.shared.box(for: edition) else { continue }
                model.scale = SCNVector3(0.62, 0.62, 0.62)
                // Pivot on the box's centre, so tilts and the drift turn it in place.
                model.position = SCNVector3(0, -CometGLB.size.y * 0.31, 0)
                let holder = SCNNode()
                holder.addChildNode(model)
                holder.eulerAngles = tilt
                holder.position = reduceMotion ? rest : SCNVector3(rest.x, rest.y - 4.5, rest.z)
                holder.opacity = reduceMotion ? 1 : 0
                scene.rootNode.addChildNode(holder)
                boxes.append((holder, rest))
            }
            if wantsEnter { enter() }
        }
    }

    /// Rises the boxes into place, once.
    func enter() {
        wantsEnter = true
        guard !entered, boxes.count == Self.layout.count else { return }
        entered = true
        guard !reduceMotion else { return }
        for (i, box) in boxes.enumerated() {
            let rise = SCNAction.group([.move(to: box.rest, duration: 1.1), .fadeIn(duration: 0.6)])
            rise.timingMode = .easeOut
            box.node.runAction(.sequence([.wait(duration: Double(i) * 0.18), rise]), forKey: "enter")
            drift(box.node, delay: 1.1 + Double(i) * 0.18, phase: Double(i))
        }
    }

    /// The hover. (Synchronous, so `runAction` isn't its async overload.)
    private func drift(_ node: SCNNode, delay: Double, phase: Double) {
        let amp = 0.12 + phase * 0.03
        let bob = SCNAction.sequence([.moveBy(x: 0, y: amp, z: 0, duration: 2.2 + phase * 0.3), .moveBy(x: 0, y: -amp, z: 0, duration: 2.2 + phase * 0.3)])
        bob.timingMode = .easeInEaseOut
        let turn = SCNAction.sequence([.rotateBy(x: 0, y: 0.16, z: 0.04, duration: 3.1), .rotateBy(x: 0, y: -0.16, z: -0.04, duration: 3.1)])
        turn.timingMode = .easeInEaseOut
        node.runAction(.sequence([.wait(duration: delay), .repeatForever(.group([bob, turn]))]), forKey: "drift")
    }
}
