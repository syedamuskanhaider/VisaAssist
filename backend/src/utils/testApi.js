require('dotenv').config();
const http = require('http');
const express = require('express');
const cors = require('cors');
const axios = require('axios');
const connectDB = require('../config/db');
const authRoutes = require('../routes/authRoutes');
const clientRoutes = require('../routes/clientRoutes');

async function runTests() {
  console.log('\n==============================================');
  console.log('--- STARTING VISA ASSIST BACKEND API TESTS ---');
  console.log('==============================================\n');

  await connectDB();

  const app = express();
  app.use(cors());
  app.use(express.json());
  app.use('/api/auth', authRoutes);
  app.use('/api/clients', clientRoutes);
  app.get('/api/health', (req, res) => res.json({ status: 'ok', database: 'MongoDB' }));

  const TEST_PORT = 5005;
  const server = app.listen(TEST_PORT);
  const baseURL = `http://localhost:${TEST_PORT}`;

  let passed = 0;
  let failed = 0;

  function assert(condition, testName) {
    if (condition) {
      console.log(` [PASS] ${testName}`);
      passed++;
    } else {
      console.error(` [FAIL] ${testName}`);
      failed++;
    }
  }

  try {
    // 1. Health check
    const healthRes = await axios.get(`${baseURL}/api/health`);
    assert(healthRes.status === 200 && healthRes.data.database === 'MongoDB', 'Health check returns MongoDB status ok');

    // 1b. Register a New Consultant
    const newConsultantRes = await axios.post(`${baseURL}/api/auth/register-consultant`, {
      fullName: 'Farhan Ali',
      email: 'farhan.ali@visaassist.pk',
      password: 'password123',
      phone: '+92 301 5566778',
      specialization: 'Schengen Work & Visit Visas',
    });
    assert(newConsultantRes.status === 201 && newConsultantRes.data.user.role === 'CONSULTANT', 'New Consultant registration succeeds with role CONSULTANT');

    // 2. Consultant Login (Syeda Muskan Haider)
    const consultantLoginRes = await axios.post(`${baseURL}/api/auth/login`, {
      email: 'muskan@visaassist.pk',
      password: 'password123',
    });
    assert(consultantLoginRes.status === 200 && consultantLoginRes.data.token, 'Consultant Login (Syeda Muskan) succeeds with JWT');
    const consultantToken = consultantLoginRes.data.token;
    assert(consultantLoginRes.data.user.role === 'CONSULTANT', 'Logged in user has role CONSULTANT');

    // 3. Client Login (Hamza Tariq)
    const clientLoginRes = await axios.post(`${baseURL}/api/auth/login`, {
      email: 'hamza.tariq@gmail.com',
      password: 'password123',
    });
    assert(clientLoginRes.status === 200 && clientLoginRes.data.token, 'Client Login (Hamza Tariq) succeeds with JWT');
    assert(clientLoginRes.data.user.role === 'CLIENT', 'Logged in user has role CLIENT');
    assert(clientLoginRes.data.application.caseCode === 'VA-EU-2026-101', 'Client login includes caseCode VA-EU-2026-101');

    // 4. Inactive Client Login Check (Ayesha Siddiqui - should be blocked)
    try {
      await axios.post(`${baseURL}/api/auth/login`, {
        email: 'ayesha.siddiqui@gmail.com',
        password: 'anypassword',
      });
      assert(false, 'Inactive client should not be allowed to log in');
    } catch (err) {
      assert(err.response && err.response.status === 403 && err.response.data.isInactive === true, 'Inactive client blocked with 403 and isInactive=true');
    }

    // 5. Client Activation (Ayesha Siddiqui using inviteOtp)
    const activateRes = await axios.post(`${baseURL}/api/auth/activate`, {
      email: 'ayesha.siddiqui@gmail.com',
      inviteOtp: '482910',
      password: 'ayeshapassword123',
    });
    assert(activateRes.status === 200 && activateRes.data.user.isActive === true, 'Client activation with OTP sets isActive=true and returns JWT');

    // 6. Login as activated client
    const ayeshaLoginRes = await axios.post(`${baseURL}/api/auth/login`, {
      email: 'ayesha.siddiqui@gmail.com',
      password: 'ayeshapassword123',
    });
    assert(ayeshaLoginRes.status === 200 && ayeshaLoginRes.data.user.fullName === 'Ayesha Siddiqui', 'Newly activated client logs in successfully');

    // 7. Consultant adds a brand new client (Add Client test)
    const addClientRes = await axios.post(
      `${baseURL}/api/clients`,
      {
        fullName: 'Bilal Ahmed',
        email: 'bilal.ahmed@gmail.com',
        phone: '+92 320 1144556',
        cnicNumber: '34101-9988776-1',
        passportNumber: 'PK8819201',
        visaCategory: 'Study Visa',
        destinationCountry: 'Italy',
      },
      {
        headers: { Authorization: `Bearer ${consultantToken}` },
      }
    );
    assert(addClientRes.status === 201 && addClientRes.data.client.fullName === 'Bilal Ahmed', 'Consultant successfully adds new client (Bilal Ahmed)');
    assert(addClientRes.data.invitation.inviteToken && addClientRes.data.invitation.inviteOtp, 'Invitation link and OTP generated for new client');
    assert(addClientRes.data.application.destinationCountry === 'Italy', 'Visa application initialized with Italy');

    // 7b. Fetch all registered consultants for selection dropdown
    const consultantsListRes = await axios.get(`${baseURL}/api/clients/consultants`, {
      headers: { Authorization: `Bearer ${consultantToken}` },
    });
    assert(consultantsListRes.status === 200 && consultantsListRes.data.consultants.length >= 3, `Dropdown consultants list endpoint returns ${consultantsListRes.data.count} consultants`);

    // 8. Consultant fetches assigned clients (Visibility check)
    const getClientsRes = await axios.get(`${baseURL}/api/clients`, {
      headers: { Authorization: `Bearer ${consultantToken}` },
    });
    const muskanClientNames = getClientsRes.data.clients.map(c => c.fullName);
    assert(muskanClientNames.includes('Hamza Tariq') && muskanClientNames.includes('Bilal Ahmed'), 'Muskan sees her assigned clients (Hamza Tariq & Bilal Ahmed)');
    assert(!muskanClientNames.includes('Ayesha Siddiqui'), 'Muskan does NOT see Ayesha Siddiqui (who is assigned to Ammara)');

    // 8b. Ammara logs in and verifies she only sees her assigned clients
    const ammaraLoginRes = await axios.post(`${baseURL}/api/auth/login`, {
      email: 'ammara@visaassist.pk',
      password: 'password123',
    });
    const ammaraClientsRes = await axios.get(`${baseURL}/api/clients`, {
      headers: { Authorization: `Bearer ${ammaraLoginRes.data.token}` },
    });
    const ammaraClientNames = ammaraClientsRes.data.clients.map(c => c.fullName);
    assert(ammaraClientNames.includes('Ayesha Siddiqui'), 'Ammara sees her assigned client (Ayesha Siddiqui)');
    assert(!ammaraClientNames.includes('Bilal Ahmed') && !ammaraClientNames.includes('Hamza Tariq'), 'Ammara does NOT see Bilal or Hamza (who are not assigned to her)');

    // 9. Unauthorized client trying to add client (Role check)
    try {
      await axios.post(
        `${baseURL}/api/clients`,
        { fullName: 'Test', email: 'test@gmail.com' },
        { headers: { Authorization: `Bearer ${clientLoginRes.data.token}` } }
      );
      assert(false, 'Client role should not be able to call addClient');
    } catch (err) {
      assert(err.response && err.response.status === 403, 'Client role rejected with 403 Forbidden on addClient');
    }

    // 10. Logout test
    const logoutRes = await axios.post(`${baseURL}/api/auth/logout`);
    assert(logoutRes.status === 200 && logoutRes.data.success === true, 'Logout endpoint returns success');

  } catch (err) {
    console.error('Test execution error:', err.message);
    if (err.response) {
      console.error('Response data:', err.response.data);
    }
    failed++;
  } finally {
    server.close();
    console.log('\n==============================================');
    console.log(`TEST SUMMARY: ${passed} PASSED, ${failed} FAILED`);
    console.log('==============================================\n');
    process.exit(failed > 0 ? 1 : 0);
  }
}

runTests();
