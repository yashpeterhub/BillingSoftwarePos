document.addEventListener('DOMContentLoaded', () => {
    const canvas = document.querySelector('#bg-canvas');
    if (!canvas) return;

    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0xf8fafc);
    scene.fog = new THREE.FogExp2(0xf8fafc, 0.05);

    const camera = new THREE.PerspectiveCamera(60, window.innerWidth / window.innerHeight, 0.1, 1000);
    camera.position.set(0, 0, 15);

    const renderer = new THREE.WebGLRenderer({ canvas: canvas, antialias: true });
    renderer.setPixelRatio(window.devicePixelRatio);
    renderer.setSize(window.innerWidth, window.innerHeight);

    // Group to hold all 3D objects
    const group = new THREE.Group();
    scene.add(group);

    // Materials
    const darkMaterial = new THREE.MeshPhysicalMaterial({
        color: 0xffffff,
        metalness: 0.1,
        roughness: 0.1,
        clearcoat: 1.0,
        clearcoatRoughness: 0.1
    });

    const wireframeMaterial = new THREE.MeshBasicMaterial({
        color: 0x3b82f6,
        wireframe: true,
        transparent: true,
        opacity: 0.3
    });

    // Create central abstract element (representing the POS/Cloud)
    const centerGeometry = new THREE.IcosahedronGeometry(3, 0);
    const centerMesh = new THREE.Mesh(centerGeometry, darkMaterial);
    const centerWire = new THREE.Mesh(centerGeometry, wireframeMaterial);
    centerWire.scale.set(1.02, 1.02, 1.02);
    group.add(centerMesh);
    group.add(centerWire);

    // Floating data particles (receipts/products)
    const particles = new THREE.Group();
    const boxGeo = new THREE.BoxGeometry(0.5, 0.5, 0.5);
    
    for(let i=0; i<40; i++) {
        const mesh = new THREE.Mesh(boxGeo, darkMaterial);
        
        // Random position within a radius
        const radius = 8 + Math.random() * 5;
        const theta = Math.random() * Math.PI * 2;
        const phi = Math.acos((Math.random() * 2) - 1);
        
        mesh.position.x = radius * Math.sin(phi) * Math.cos(theta);
        mesh.position.y = radius * Math.sin(phi) * Math.sin(theta);
        mesh.position.z = radius * Math.cos(phi);
        
        // Random rotation
        mesh.rotation.x = Math.random() * Math.PI;
        mesh.rotation.y = Math.random() * Math.PI;
        
        // Store initial position for animation
        mesh.userData = {
            initX: mesh.position.x,
            initY: mesh.position.y,
            initZ: mesh.position.z,
            speed: Math.random() * 0.02 + 0.01
        };
        
        particles.add(mesh);
    }
    group.add(particles);

    // Lighting
    const ambientLight = new THREE.AmbientLight(0xffffff, 0.2);
    scene.add(ambientLight);

    // Neon Blue Light
    const blueLight = new THREE.PointLight(0x3b82f6, 5, 20);
    blueLight.position.set(5, 5, 5);
    scene.add(blueLight);

    // Neon Purple Light
    const purpleLight = new THREE.PointLight(0x8b5cf6, 5, 20);
    purpleLight.position.set(-5, -5, 5);
    scene.add(purpleLight);

    // Animation Loop
    let time = 0;
    
    // Mouse tracking for parallax
    let mouseX = 0;
    let mouseY = 0;
    let targetX = 0;
    let targetY = 0;
    
    const windowHalfX = window.innerWidth / 2;
    const windowHalfY = window.innerHeight / 2;
    
    document.addEventListener('mousemove', (event) => {
        mouseX = (event.clientX - windowHalfX);
        mouseY = (event.clientY - windowHalfY);
    });

    const animate = () => {
        requestAnimationFrame(animate);
        time += 0.01;

        // Rotate central object
        centerMesh.rotation.x += 0.005;
        centerMesh.rotation.y += 0.01;
        centerWire.rotation.x += 0.005;
        centerWire.rotation.y += 0.01;

        // Animate particles
        particles.children.forEach((child) => {
            child.rotation.x += 0.01;
            child.rotation.y += 0.01;
            // Float up and down
            child.position.y = child.userData.initY + Math.sin(time + child.userData.initX) * 1.5;
        });

        // Rotate the entire group slowly
        group.rotation.y = time * 0.1;

        // Parallax effect
        targetX = mouseX * 0.001;
        targetY = mouseY * 0.001;
        
        camera.position.x += (targetX - camera.position.x) * 0.05;
        camera.position.y += (-targetY - camera.position.y) * 0.05;
        camera.lookAt(scene.position);

        renderer.render(scene, camera);
    };

    animate();

    // Resize handler
    window.addEventListener('resize', () => {
        camera.aspect = window.innerWidth / window.innerHeight;
        camera.updateProjectionMatrix();
        renderer.setSize(window.innerWidth, window.innerHeight);
    });
});
