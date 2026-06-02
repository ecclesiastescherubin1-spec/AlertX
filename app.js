/*
 * AlertX Core Logic Engine
 * Standalone Mobile-First PWA
 */

// Global App State
const state = {
  status: 'safe', // 'safe', 'countdown', 'alerting'
  activeTab: 'tab-sos',
  sirenMuted: false,
  shakeEnabled: true,
  
  // Patient Profile Data
  profile: {
    name: 'John Doe',
    age: 68,
    blood: 'O+',
    conditions: 'Hypertension, Chronic Heart Disease',
    allergies: 'Penicillin',
    medications: 'Lisinopril 10mg daily',
    syncCode: ''
  },
  
  // Emergency Contacts
  contacts: [
    { id: 1, name: 'Mary Doe', relation: 'Sister', phone: '+1 555-0293' },
    { id: 2, name: 'Dr. Evelyn Smith', relation: 'Primary Cardiologist', phone: '+1 555-9092' }
  ],
  
  // Geolocation
  location: {
    lat: 37.7749, // Default San Francisco
    lng: -122.4194,
    accuracy: 10
  },
  
  // Caregiver Monitoring Details
  caregiver: {
    connected: false,
    syncCode: '',
    patientName: '',
    patientAge: '',
    patientBlood: '',
    patientConditions: '',
    patientAllergies: '',
    patientMedications: '',
    patientLat: null,
    patientLng: null,
    emsDispatched: false,
    emsEtaTimer: null
  },
  
  // Audio alarm synthesizers
  audioCtx: null,
  sirenInterval: null,
  
  // MQTT Sync client
  mqttClient: null,
  mqttTopic: '',
  isClientConnected: false
};

// Map objects
let map = null;
let patientMarker = null;
let caregiverMarker = null;
let routeLine = null;
let movementInterval = null;

// Initialize on Document Loaded
document.addEventListener('DOMContentLoaded', () => {
  initPWA();
  loadLocalStorage();
  setupTabRouting();
  setupProfileForms();
  setupContactsUI();
  setupSOSControls();
  setupCaregiverDesk();
  initSensorAccess();
  initMQTT();
  startGPS();
});

/* ==========================================================================
   1. PWA & OFFLINE SETUP
   ========================================================================== */
function initPWA() {
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('./sw.js')
        .then(reg => console.log('Service Worker Registered successfully', reg.scope))
        .catch(err => console.error('Service Worker Registration failed', err));
    });
  }
}

/* ==========================================================================
   2. DATA & LOCAL STORAGE
   ========================================================================== */
function loadLocalStorage() {
  // Load Profile
  const storedProfile = localStorage.getItem('alertx_profile');
  if (storedProfile) {
    state.profile = JSON.parse(storedProfile);
  } else {
    // Generate fresh random 6-character sync code
    state.profile.syncCode = 'AX-' + Math.floor(1000 + Math.random() * 9000);
    saveProfile();
  }
  
  // Load Contacts
  const storedContacts = localStorage.getItem('alertx_contacts');
  if (storedContacts) {
    state.contacts = JSON.parse(storedContacts);
  } else {
    saveContacts();
  }
  
  // Populate UI fields
  updateProfileCardUI();
  
  // Input fields default
  document.getElementById('input-name').value = state.profile.name;
  document.getElementById('input-age').value = state.profile.age;
  document.getElementById('input-blood').value = state.profile.blood;
  document.getElementById('input-conditions').value = state.profile.conditions;
  document.getElementById('input-allergies').value = state.profile.allergies;
  document.getElementById('input-medications').value = state.profile.medications;
  
  // Code sync elements
  document.getElementById('display-sync-code').innerText = state.profile.syncCode;
  document.getElementById('card-sync').innerText = state.profile.syncCode;
}

function saveProfile() {
  localStorage.setItem('alertx_profile', JSON.stringify(state.profile));
}

function saveContacts() {
  localStorage.setItem('alertx_contacts', JSON.stringify(state.contacts));
}

function updateProfileCardUI() {
  document.getElementById('card-name').innerText = state.profile.name;
  document.getElementById('card-age').innerText = state.profile.age;
  document.getElementById('card-blood').innerText = state.profile.blood;
  document.getElementById('card-conditions').innerText = state.profile.conditions || 'None Reported';
  document.getElementById('card-allergies').innerText = state.profile.allergies || 'None';
  document.getElementById('card-medications').innerText = state.profile.medications || 'None';
}

/* ==========================================================================
   3. TAB NAVIGATION
   ========================================================================== */
function setupTabRouting() {
  const tabs = document.querySelectorAll('.tab-item');
  const panes = document.querySelectorAll('.tab-pane');
  
  tabs.forEach(tab => {
    tab.addEventListener('click', () => {
      const targetTab = tab.getAttribute('data-tab');
      
      tabs.forEach(t => t.classList.remove('active'));
      panes.forEach(p => p.classList.remove('active'));
      
      tab.classList.add('active');
      const pane = document.getElementById(targetTab);
      pane.classList.add('active');
      
      state.activeTab = targetTab;
      
      // Special Map resize trigger on opening caregiver desk
      if (targetTab === 'tab-caregiver' && state.caregiver.connected) {
        setTimeout(() => {
          if (map) {
            map.invalidateSize();
          } else {
            initLeafletMap();
          }
        }, 100);
      }
    });
  });
}

/* ==========================================================================
   4. WEB AUDIO ALARM SYNTHESIZER
   ========================================================================== */
function getAudioContext() {
  if (!state.audioCtx) {
    state.audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  }
  if (state.audioCtx.state === 'suspended') {
    state.audioCtx.resume();
  }
  return state.audioCtx;
}

// Synthesizes a ticking sound for the countdown
function playTickSound() {
  if (state.sirenMuted) return;
  try {
    const ctx = getAudioContext();
    const osc = ctx.createOscillator();
    const gainNode = ctx.createGain();
    
    osc.type = 'sine';
    osc.frequency.setValueAtTime(800, ctx.currentTime); // High pitch pop
    
    gainNode.gain.setValueAtTime(0.3, ctx.currentTime);
    gainNode.gain.exponentialRampToValueAtTime(0.01, ctx.currentTime + 0.08);
    
    osc.connect(gainNode);
    gainNode.connect(ctx.destination);
    
    osc.start();
    osc.stop(ctx.currentTime + 0.1);
  } catch (e) {
    console.warn('Audio ticks failed', e);
  }
}

// Synthesizes a loud emergency warble siren
function startSiren() {
  if (state.sirenMuted) return;
  try {
    const ctx = getAudioContext();
    const osc1 = ctx.createOscillator();
    const osc2 = ctx.createOscillator();
    const gainNode = ctx.createGain();
    
    osc1.type = 'sawtooth';
    osc2.type = 'triangle';
    
    // Set frequency modulation
    osc1.frequency.setValueAtTime(650, ctx.currentTime);
    osc2.frequency.setValueAtTime(658, ctx.currentTime); // Chorus effect
    
    gainNode.gain.setValueAtTime(0.5, ctx.currentTime);
    
    osc1.connect(gainNode);
    osc2.connect(gainNode);
    gainNode.connect(ctx.destination);
    
    osc1.start();
    osc2.start();
    
    let high = true;
    state.sirenInterval = setInterval(() => {
      if (state.sirenMuted) {
        gainNode.gain.setValueAtTime(0, ctx.currentTime);
        return;
      }
      gainNode.gain.setValueAtTime(0.5, ctx.currentTime);
      const targetFreq = high ? 850 : 550;
      // Smooth frequency transition
      osc1.frequency.linearRampToValueAtTime(targetFreq, ctx.currentTime + 0.3);
      osc2.frequency.linearRampToValueAtTime(targetFreq + 8, ctx.currentTime + 0.3);
      high = !high;
    }, 400);
    
    // Keep reference to stop nodes later
    state.activeOscillators = [osc1, osc2, gainNode];
  } catch (e) {
    console.warn('Audio siren failed to start', e);
  }
}

function stopSiren() {
  if (state.sirenInterval) {
    clearInterval(state.sirenInterval);
    state.sirenInterval = null;
  }
  
  if (state.activeOscillators) {
    state.activeOscillators.forEach(node => {
      try {
        node.disconnect();
        node.stop();
      } catch (err) {}
    });
    state.activeOscillators = null;
  }
}

/* ==========================================================================
   5. SHAKE SENSOR & HARDWARE
   ========================================================================== */
function initSensorAccess() {
  const shakeToggle = document.getElementById('shake-toggle-sensor');
  
  shakeToggle.addEventListener('change', (e) => {
    state.shakeEnabled = e.target.checked;
    showToast(state.shakeEnabled ? 'Shake detection activated' : 'Shake detection deactivated', 'info');
    
    // Request permission on iOS 13+ devices
    if (state.shakeEnabled && typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission === 'function') {
      DeviceMotionEvent.requestPermission()
        .then(permissionState => {
          if (permissionState === 'granted') {
            window.addEventListener('devicemotion', handleDeviceMotion);
          } else {
            showToast('Shake sensor permission denied.', 'error');
            shakeToggle.checked = false;
            state.shakeEnabled = false;
          }
        })
        .catch(err => {
          console.error('Sensor request failed', err);
          showToast('Could not register accelerometer.', 'error');
        });
    }
  });

  // Try binding immediately for non-iOS or pre-approved browsers
  if (state.shakeEnabled && typeof DeviceMotionEvent !== 'undefined') {
    window.addEventListener('devicemotion', handleDeviceMotion);
  }
}

let lastAcceleration = { x: 0, y: 0, z: 0 };
let lastShakeTime = 0;
const SHAKE_THRESHOLD = 15; // m/s^2 acceleration shift threshold

function handleDeviceMotion(event) {
  if (!state.shakeEnabled || state.status !== 'safe') return;

  const accel = event.accelerationIncludingGravity || event.acceleration;
  if (!accel || accel.x === null) return;

  const deltaX = Math.abs(accel.x - lastAcceleration.x);
  const deltaY = Math.abs(accel.y - lastAcceleration.y);
  const deltaZ = Math.abs(accel.z - lastAcceleration.z);

  // If major movement detected across two axes
  if ((deltaX > SHAKE_THRESHOLD && deltaY > SHAKE_THRESHOLD) || 
      (deltaY > SHAKE_THRESHOLD && deltaZ > SHAKE_THRESHOLD) || 
      (deltaX > SHAKE_THRESHOLD && deltaZ > SHAKE_THRESHOLD)) {
    
    const now = Date.now();
    if (now - lastShakeTime > 1500) { // Throttle trigger
      lastShakeTime = now;
      showToast('Sudden motion/shake detected!', 'error');
      triggerSOSCountdown('Shake Trigger');
    }
  }

  lastAcceleration = { x: accel.x, y: accel.y, z: accel.z };
}

// GPS Tracking
function startGPS() {
  if ('geolocation' in navigator) {
    navigator.geolocation.watchPosition(
      (position) => {
        state.location.lat = position.coords.latitude;
        state.location.lng = position.coords.longitude;
        state.location.accuracy = position.coords.accuracy;
        
        // Push GPS location updates if client is connected and active
        publishPatientUpdate();
      },
      (error) => {
        console.warn('GPS watch failed, using mock data.', error.message);
      },
      { enableHighAccuracy: true, timeout: 10000, maximumAge: 0 }
    );
  }
}

/* ==========================================================================
   6. MQTT NETWORK SYNC
   ========================================================================== */
function initMQTT() {
  console.log('Connecting to public MQTT Broker...');
  // Connect to public secure WebSockets HiveMQ broker
  state.mqttClient = mqtt.connect('wss://broker.hivemq.com:8884/mqtt');
  
  state.mqttClient.on('connect', () => {
    state.isClientConnected = true;
    console.log('MQTT broker connected.');
    
    // Subscribe to patient's own channel to receive caregiver command requests (like resolve/ping)
    state.mqttTopic = `alertx/sync/${state.profile.syncCode}`;
    state.mqttClient.subscribe(state.mqttTopic);
    
    document.getElementById('connection-status').innerText = 'Sync Active: ' + state.profile.syncCode;
    document.getElementById('sync-connection-text').innerText = 'Synchronized with Cloud Server';
    
    // Proactively publish status
    publishPatientUpdate();
  });

  state.mqttClient.on('message', (topic, message) => {
    try {
      const data = JSON.parse(message.toString());
      console.log('Received Message:', data);
      
      // Patient Device Message Handling
      if (data.sender !== 'patient') {
        if (data.type === 'ping') {
          publishPatientUpdate();
        } 
        else if (data.type === 'sos_resolve') {
          resolveSOS(true);
        }
        else if (data.type === 'ems_dispatch') {
          showToast(`Emergency: Caregiver dispatched EMS! (ETA: ${data.eta})`, 'success');
          // Update status banner
          document.getElementById('system-status-text').innerText = `EMS DISPATCHED (${data.eta})`;
          document.getElementById('system-status-dot').style.backgroundColor = 'var(--color-orange)';
        }
      }
      
      // Caregiver Device Message Handling
      if (state.caregiver.connected && data.sender === 'patient') {
        if (data.type === 'status') {
          updateCaregiverDashboardData(data);
        }
        else if (data.type === 'sos_trigger') {
          triggerCaregiverAlertUI(data);
        }
        else if (data.type === 'sos_resolve') {
          resolveCaregiverAlertUI();
        }
      }
    } catch (e) {
      console.error('Error handling sync message', e);
    }
  });

  state.mqttClient.on('close', () => {
    state.isClientConnected = false;
    document.getElementById('connection-status').innerText = 'Sync Offline';
    document.getElementById('sync-connection-text').innerText = 'Reconnecting to cloud server...';
  });
}

// Publish patient details & GPS to broker
function publishPatientUpdate() {
  if (!state.isClientConnected || !state.mqttClient) return;
  
  const payload = {
    sender: 'patient',
    type: 'status',
    status: state.status,
    name: state.profile.name,
    age: state.profile.age,
    blood: state.profile.blood,
    conditions: state.profile.conditions,
    allergies: state.profile.allergies,
    medications: state.profile.medications,
    lat: state.location.lat,
    lng: state.location.lng,
    accuracy: state.location.accuracy
  };
  
  state.mqttClient.publish(state.mqttTopic, JSON.stringify(payload));
}

// Patient triggers active emergency broadcast
function publishSOSBroadcast(triggerType) {
  if (!state.isClientConnected || !state.mqttClient) return;
  
  const payload = {
    sender: 'patient',
    type: 'sos_trigger',
    trigger: triggerType,
    name: state.profile.name,
    age: state.profile.age,
    blood: state.profile.blood,
    conditions: state.profile.conditions,
    allergies: state.profile.allergies,
    medications: state.profile.medications,
    lat: state.location.lat,
    lng: state.location.lng
  };
  
  state.mqttClient.publish(state.mqttTopic, JSON.stringify(payload));
}

// Caregiver publishes resolve state
function publishCaregiverResolve() {
  if (!state.isClientConnected || !state.mqttClient || !state.caregiver.syncCode) return;
  
  const payload = {
    sender: 'caregiver',
    type: 'sos_resolve'
  };
  
  state.mqttClient.publish(`alertx/sync/${state.caregiver.syncCode}`, JSON.stringify(payload));
}

// Caregiver publishes EMS dispatch
function publishEMSDispatch(eta) {
  if (!state.isClientConnected || !state.mqttClient || !state.caregiver.syncCode) return;
  
  const payload = {
    sender: 'caregiver',
    type: 'ems_dispatch',
    eta: eta
  };
  
  state.mqttClient.publish(`alertx/sync/${state.caregiver.syncCode}`, JSON.stringify(payload));
}

/* ==========================================================================
   7. SOS TAB CONTROLS & TIMERS
   ========================================================================== */
let countdownTimer = null;

function setupSOSControls() {
  const sosBtn = document.getElementById('sos-btn-trigger');
  const cancelBtn = document.getElementById('btn-countdown-cancel');
  
  // Simulated desktop buttons
  document.getElementById('btn-simulate-shake').addEventListener('click', () => {
    triggerSOSCountdown('Simulated Shake');
  });
  
  document.getElementById('btn-simulate-fall').addEventListener('click', () => {
    triggerSOSCountdown('Fall Detector');
  });
  
  // Sound Mute Toggle
  const muteBtn = document.getElementById('sound-mute-btn');
  muteBtn.addEventListener('click', () => {
    state.sirenMuted = !state.sirenMuted;
    if (state.sirenMuted) {
      muteBtn.innerHTML = '<i class="fa-solid fa-volume-xmark"></i>';
      muteBtn.classList.add('muted');
      stopSiren();
      showToast('Alarms muted', 'info');
    } else {
      muteBtn.innerHTML = '<i class="fa-solid fa-volume-high"></i>';
      muteBtn.classList.remove('muted');
      showToast('Alarms enabled', 'info');
    }
  });

  // Hold to trigger SOS
  let holdTimeout;
  
  sosBtn.addEventListener('mousedown', () => {
    holdTimeout = setTimeout(() => {
      triggerSOSCountdown('Manual Trigger');
    }, 600);
  });

  sosBtn.addEventListener('mouseup', () => {
    clearTimeout(holdTimeout);
  });

  sosBtn.addEventListener('touchstart', (e) => {
    e.preventDefault();
    holdTimeout = setTimeout(() => {
      triggerSOSCountdown('Manual Trigger');
    }, 600);
  });

  sosBtn.addEventListener('touchend', () => {
    clearTimeout(holdTimeout);
  });

  // Cancel Button
  cancelBtn.addEventListener('click', () => {
    cancelSOSCountdown();
  });
}

function triggerSOSCountdown(triggerSource) {
  if (state.status !== 'safe') return;
  
  state.status = 'countdown';
  getAudioContext(); // Pre-trigger audio authorization
  
  const overlay = document.getElementById('countdown-overlay');
  const timerText = document.getElementById('countdown-timer-text');
  const progressRing = document.getElementById('timer-progress-ring');
  
  overlay.classList.add('show');
  
  let timeLeft = 5;
  timerText.innerText = timeLeft;
  
  // Reset dashoffset
  progressRing.style.strokeDashoffset = 0;
  playTickSound();
  
  // Circular ring animation (length 471.2)
  const totalDash = 471.2;
  
  countdownTimer = setInterval(() => {
    timeLeft--;
    timerText.innerText = timeLeft;
    
    // Animate progress circle
    const offset = totalDash * (1 - (timeLeft / 5));
    progressRing.style.strokeDashoffset = offset;
    
    if (timeLeft > 0) {
      playTickSound();
    }
    
    if (timeLeft <= 0) {
      clearInterval(countdownTimer);
      triggerActiveSOS(triggerSource);
    }
  }, 1000);
  
  // Device Tactile Alert
  if ('vibrate' in navigator) {
    navigator.vibrate([100, 50, 100, 50, 150]);
  }
}

function cancelSOSCountdown() {
  if (state.status !== 'countdown') return;
  
  clearInterval(countdownTimer);
  state.status = 'safe';
  
  document.getElementById('countdown-overlay').classList.remove('show');
  showToast('SOS alert cancelled', 'success');
  
  if ('vibrate' in navigator) {
    navigator.vibrate(50);
  }
  
  publishPatientUpdate();
}

function triggerActiveSOS(triggerSource) {
  state.status = 'alerting';
  document.getElementById('countdown-overlay').classList.remove('show');
  
  // Vibrate patterns
  if ('vibrate' in navigator) {
    navigator.vibrate([800, 300, 800, 300, 800]);
  }
  
  // Header badges update
  document.getElementById('system-status-text').innerText = 'EMERGENCY ACTIVE';
  document.getElementById('system-status-dot').className = 'status-dot alerting';
  
  // Start Siren Audio Synth
  startSiren();
  
  // Sync to Caregiver via WebSocket broker
  publishSOSBroadcast(triggerSource);
  publishPatientUpdate();
  
  showToast('CRITICAL SOS DISPATCHED!', 'error');
}

// Resolves patient local SOS
function resolveSOS(fromCaregiver = false) {
  if (state.status !== 'alerting') return;
  
  state.status = 'safe';
  stopSiren();
  
  // Update header UI
  document.getElementById('system-status-text').innerText = 'Monitored';
  document.getElementById('system-status-dot').className = 'status-dot';
  
  showToast(fromCaregiver ? 'Alert resolved by Caregiver' : 'Emergency resolved', 'success');
  
  if ('vibrate' in navigator) {
    navigator.vibrate(100);
  }
  
  publishPatientUpdate();
}

/* ==========================================================================
   8. PATIENT PROFILE CARD SETUP
   ========================================================================== */
function setupProfileForms() {
  const form = document.getElementById('profile-edit-form');
  
  form.addEventListener('submit', (e) => {
    e.preventDefault();
    
    state.profile.name = document.getElementById('input-name').value;
    state.profile.age = parseInt(document.getElementById('input-age').value);
    state.profile.blood = document.getElementById('input-blood').value;
    state.profile.conditions = document.getElementById('input-conditions').value;
    state.profile.allergies = document.getElementById('input-allergies').value;
    state.profile.medications = document.getElementById('input-medications').value;
    
    saveProfile();
    updateProfileCardUI();
    publishPatientUpdate();
    
    showToast('Medical Health Card Saved', 'success');
  });
}

/* ==========================================================================
   9. EMERGENCY CONTACTS REGISTRY
   ========================================================================== */
function setupContactsUI() {
  const form = document.getElementById('contact-add-form');
  const copyBtn = document.getElementById('btn-copy-code');
  
  copyBtn.addEventListener('click', () => {
    navigator.clipboard.writeText(state.profile.syncCode)
      .then(() => showToast('Sync code copied to clipboard!', 'success'))
      .catch(() => showToast('Copy failed. Sync Code: ' + state.profile.syncCode, 'info'));
  });
  
  form.addEventListener('submit', (e) => {
    e.preventDefault();
    
    const nameInput = document.getElementById('contact-name');
    const relationInput = document.getElementById('contact-relationship');
    const phoneInput = document.getElementById('contact-phone');
    
    const newContact = {
      id: Date.now(),
      name: nameInput.value,
      relation: relationInput.value,
      phone: phoneInput.value
    };
    
    state.contacts.push(newContact);
    saveContacts();
    renderContactsList();
    
    // Reset Form
    nameInput.value = '';
    relationInput.value = '';
    phoneInput.value = '';
    
    showToast('Contact added successfully', 'success');
  });
  
  renderContactsList();
}

function renderContactsList() {
  const container = document.getElementById('contact-list-container');
  container.innerHTML = '';
  
  if (state.contacts.length === 0) {
    container.innerHTML = `<p class="card-header-desc" style="text-align:center;">No emergency contacts added yet.</p>`;
    return;
  }
  
  state.contacts.forEach(contact => {
    const card = document.createElement('div');
    card.className = 'contact-card';
    card.innerHTML = `
      <div class="contact-avatar">
        <i class="fa-solid fa-user-shield"></i>
      </div>
      <div class="contact-details">
        <h4 class="contact-name">${contact.name}</h4>
        <span class="contact-relation">${contact.relation} • ${contact.phone}</span>
      </div>
      <button class="btn-delete-contact" data-id="${contact.id}" title="Remove Contact">
        <i class="fa-solid fa-trash-can"></i>
      </button>
    `;
    
    // Bind Delete action
    card.querySelector('.btn-delete-contact').addEventListener('click', (e) => {
      const id = parseInt(e.currentTarget.getAttribute('data-id'));
      state.contacts = state.contacts.filter(c => c.id !== id);
      saveContacts();
      renderContactsList();
      showToast('Contact removed', 'info');
    });
    
    container.appendChild(card);
  });
}

/* ==========================================================================
   10. CAREGIVER MONITORING DESK
   ========================================================================== */
function setupCaregiverDesk() {
  const connectForm = document.getElementById('caregiver-connect-form');
  const disconnectBtn = document.getElementById('btn-disconnect-patient');
  const resolveBtn = document.getElementById('btn-caregiver-resolve');
  const emsBtn = document.getElementById('btn-ems-dispatch');
  const walkBtn = document.getElementById('btn-simulate-movement');
  
  // Connection Form
  connectForm.addEventListener('submit', (e) => {
    e.preventDefault();
    
    const code = document.getElementById('input-sync-code').value.trim().toUpperCase();
    if (!code.startsWith('AX-')) {
      showToast('Invalid Code Format. Format: AX-1234', 'error');
      return;
    }
    
    // Connect to Patient Channel
    state.caregiver.syncCode = code;
    state.caregiver.connected = true;
    
    // Subscribe to specific patient topic on MQTT
    state.mqttClient.subscribe(`alertx/sync/${code}`);
    
    // Send state request ping
    state.mqttClient.publish(`alertx/sync/${code}`, JSON.stringify({
      sender: 'caregiver',
      type: 'ping'
    }));
    
    // Show Dashboard panels
    document.getElementById('caregiver-setup-card').style.display = 'none';
    document.getElementById('monitoring-desk').classList.add('active');
    
    showToast(`Linked to Channel ${code}`, 'success');
    
    // Initialize map
    setTimeout(() => {
      initLeafletMap();
    }, 100);
  });
  
  // Disconnect
  disconnectBtn.addEventListener('click', () => {
    if (state.caregiver.syncCode) {
      state.mqttClient.unsubscribe(`alertx/sync/${state.caregiver.syncCode}`);
    }
    
    // Reset details
    state.caregiver.connected = false;
    state.caregiver.syncCode = '';
    stopMovementSimulation();
    
    document.getElementById('caregiver-setup-card').style.display = 'block';
    document.getElementById('monitoring-desk').classList.remove('active');
    document.getElementById('caregiver-sos-alert').classList.remove('show');
    stopSiren();
    
    // Clear Map
    if (map) {
      map.remove();
      map = null;
    }
    
    showToast('Caregiver monitor disconnected', 'info');
  });
  
  // Resolve Emergency Alert from Caregiver view
  resolveBtn.addEventListener('click', () => {
    publishCaregiverResolve();
    resolveCaregiverAlertUI();
  });
  
  // Dispatch EMS Services Simulation
  emsBtn.addEventListener('click', () => {
    if (state.caregiver.emsDispatched) return;
    
    state.caregiver.emsDispatched = true;
    publishEMSDispatch('ETA: 6m 12s');
    
    const emsHud = document.getElementById('ems-dispatch-hud');
    const timerText = document.getElementById('ems-eta-timer');
    emsHud.classList.add('active');
    
    let totalSecs = 372; // 6m 12s
    state.caregiver.emsEtaTimer = setInterval(() => {
      totalSecs--;
      if (totalSecs <= 0) {
        clearInterval(state.caregiver.emsEtaTimer);
        timerText.innerText = 'EMS ARRIVED';
      } else {
        const mins = Math.floor(totalSecs / 60);
        const secs = totalSecs % 60;
        timerText.innerText = `Estimated ETA: ${mins}m ${secs}s`;
      }
    }, 1000);
    
    showToast('EMS Services Alerted & En Route!', 'success');
  });

  // Simulated GPS Movement button
  walkBtn.addEventListener('click', () => {
    toggleMovementSimulation();
  });
}

function updateCaregiverDashboardData(data) {
  state.caregiver.patientName = data.name;
  state.caregiver.patientAge = data.age;
  state.caregiver.patientBlood = data.blood;
  state.caregiver.patientConditions = data.conditions;
  state.caregiver.patientAllergies = data.allergies;
  state.caregiver.patientMedications = data.medications;
  state.caregiver.patientLat = data.lat;
  state.caregiver.patientLng = data.lng;
  
  // Update UI Panels
  document.getElementById('desk-patient-name').innerText = data.name;
  document.getElementById('desk-patient-age').innerText = data.age;
  document.getElementById('desk-patient-blood').innerText = data.blood;
  document.getElementById('desk-patient-conditions').innerText = data.conditions || 'None';
  document.getElementById('desk-patient-allergies').innerText = data.allergies || 'None';
  document.getElementById('desk-patient-medications').innerText = data.medications || 'None';
  
  // Update Dot marker on caregiver header
  const statusDot = document.getElementById('desk-status-dot');
  if (data.status === 'alerting') {
    statusDot.className = 'status-dot alerting';
  } else {
    statusDot.className = 'status-dot';
  }
  
  // Update leaflet map marker
  updateMapPosition(data.lat, data.lng);
}

function triggerCaregiverAlertUI(data) {
  stopSiren(); // prevent overlays
  
  // Pop up full screen emergency overlay on caregiver tab
  const alertOverlay = document.getElementById('caregiver-sos-alert');
  document.getElementById('alert-display-name').innerText = data.name;
  document.getElementById('alert-display-blood').innerText = data.blood;
  document.getElementById('alert-display-age').innerText = data.age;
  document.getElementById('alert-display-conditions').innerText = data.conditions || 'None';
  document.getElementById('alert-display-allergies').innerText = data.allergies || 'None';
  
  // Bind dial telephone action dynamically
  const telBtn = document.getElementById('btn-caregiver-call');
  const patientContact = state.contacts.find(c => c.name.toLowerCase().includes('daughter') || c.name.toLowerCase().includes('sister'));
  telBtn.href = `tel:${patientContact ? patientContact.phone : '+15550199'}`;
  
  alertOverlay.classList.add('show');
  
  // Trigger sound alarm
  startSiren();
  
  // Update map marker coordinates
  updateMapPosition(data.lat, data.lng);
  
  // Push alert notice in logs
  showToast(`EMERGENCY SOS: ${data.name} triggered alert!`, 'error');
}

function resolveCaregiverAlertUI() {
  const alertOverlay = document.getElementById('caregiver-sos-alert');
  alertOverlay.classList.remove('show');
  
  // Reset EMS HUD
  state.caregiver.emsDispatched = false;
  document.getElementById('ems-dispatch-hud').classList.remove('active');
  if (state.caregiver.emsEtaTimer) {
    clearInterval(state.caregiver.emsEtaTimer);
    state.caregiver.emsEtaTimer = null;
  }
  
  // Turn off sound siren
  stopSiren();
  
  showToast('Patient emergency resolved.', 'success');
}

/* ==========================================================================
   11. LEAFLET MAP CONTROLLER
   ========================================================================== */
function initLeafletMap() {
  if (map) return;
  
  // Initial coordinates (Default SF)
  const initialLat = state.caregiver.patientLat || 37.7749;
  const initialLng = state.caregiver.patientLng || -122.4194;
  
  // Setup Leaflet map instance
  map = L.map('map', {
    zoomControl: true,
    attributionControl: false
  }).setView([initialLat, initialLng], 15);
  
  // Add dark-theme styling map tiles
  L.tileLayer('https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png', {
    maxZoom: 19
  }).addTo(map);
  
  // Custom styled HTML element markers
  const patientIcon = L.divIcon({
    className: 'custom-leaflet-marker-patient',
    iconSize: [16, 16],
    iconAnchor: [8, 8]
  });
  
  const caregiverIcon = L.divIcon({
    className: 'custom-leaflet-marker-caregiver',
    iconSize: [16, 16],
    iconAnchor: [8, 8]
  });
  
  // Add Patient marker
  patientMarker = L.marker([initialLat, initialLng], { icon: patientIcon }).addTo(map);
  
  // Caregiver position (offset mock coordinates)
  const cgLat = initialLat + 0.003;
  const cgLng = initialLng + 0.004;
  caregiverMarker = L.marker([cgLat, cgLng], { icon: caregiverIcon }).addTo(map);
  
  // Draw direct dotted path link
  routeLine = L.polyline([[cgLat, cgLng], [initialLat, initialLng]], {
    color: 'var(--color-blue)',
    weight: 2,
    dashArray: '5, 10'
  }).addTo(map);
}

function updateMapPosition(lat, lng) {
  if (!map || !patientMarker) return;
  
  const newLatLng = new L.LatLng(lat, lng);
  patientMarker.setLatLng(newLatLng);
  
  // Center map on patient
  map.panTo(newLatLng);
  
  // Update polyline route path
  if (caregiverMarker && routeLine) {
    const cgLatLng = caregiverMarker.getLatLng();
    routeLine.setLatLngs([cgLatLng, newLatLng]);
  }
}

// Movement Simulation Engine (Patient walk/fall path)
function toggleMovementSimulation() {
  const btn = document.getElementById('btn-simulate-movement');
  if (movementInterval) {
    stopMovementSimulation();
    btn.innerHTML = '<i class="fa-solid fa-route"></i> Simulate Live Patient Walk';
    btn.style.color = 'var(--text-secondary)';
    showToast('Location simulation stopped', 'info');
  } else {
    btn.innerHTML = '<i class="fa-solid fa-stop"></i> Stop Location Simulation';
    btn.style.color = 'var(--color-red)';
    showToast('Simulating live GPS walk coordinates...', 'success');
    
    let heading = 45; // movement degrees
    movementInterval = setInterval(() => {
      // Offset coords slightly
      heading += (Math.random() - 0.5) * 20; // random drift
      const rad = heading * Math.PI / 180;
      const dist = 0.00015; // speed
      
      const newLat = (state.caregiver.patientLat || 37.7749) + Math.sin(rad) * dist;
      const newLng = (state.caregiver.patientLng || -122.4194) + Math.cos(rad) * dist;
      
      // Update local state (caregiver side)
      state.caregiver.patientLat = newLat;
      state.caregiver.patientLng = newLng;
      
      // Draw new marker points
      updateMapPosition(newLat, newLng);
      
      // Publish event as if patient was transmitting
      if (state.mqttClient && state.caregiver.syncCode) {
        const fakePayload = {
          sender: 'patient',
          type: 'status',
          status: state.status,
          name: state.profile.name,
          age: state.profile.age,
          blood: state.profile.blood,
          conditions: state.profile.conditions,
          allergies: state.profile.allergies,
          medications: state.profile.medications,
          lat: newLat,
          lng: newLng,
          accuracy: 5
        };
        state.mqttClient.publish(`alertx/sync/${state.caregiver.syncCode}`, JSON.stringify(fakePayload));
      }
    }, 1500);
  }
}

function stopMovementSimulation() {
  if (movementInterval) {
    clearInterval(movementInterval);
    movementInterval = null;
  }
}

/* ==========================================================================
   12. TOAST SYSTEM UTILITIES
   ========================================================================== */
function showToast(message, type = 'info') {
  const container = document.getElementById('toast-container');
  const toast = document.createElement('div');
  toast.className = `toast ${type}`;
  
  let icon = '<i class="fa-solid fa-bell"></i>';
  if (type === 'success') icon = '<i class="fa-solid fa-circle-check"></i>';
  if (type === 'error') icon = '<i class="fa-solid fa-circle-exclamation"></i>';
  if (type === 'info') icon = '<i class="fa-solid fa-circle-info"></i>';
  
  toast.innerHTML = `${icon} <span>${message}</span>`;
  container.appendChild(toast);
  
  // Fade out and remove
  setTimeout(() => {
    toast.classList.add('fade-out');
    setTimeout(() => {
      toast.remove();
    }, 300);
  }, 3500);
}
