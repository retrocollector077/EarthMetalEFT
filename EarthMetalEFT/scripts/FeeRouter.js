const FeeRouter = (() => {
  // CONFIGURATION
  const PAYOUT_WALLET = 'bc1q59lrkvzn3ylspmy9fy58uc69xz0tj0j32v0na0'; // Your payout address
  const PLATFORM_FEE = 0.015; // 1.5%
  const NETWORK_FEE = 0.005;  // 0.5%
  const TOTAL_FEE_RATE = PLATFORM_FEE + NETWORK_FEE; // 2.0%
  const MIN_FEE_SATS = 1000; // Minimum fee in sats
  const DUST_THRESHOLD = 546; // Bitcoin dust limit

  // FEE CALCULATION
  function calculate(tokenAmount, priceInSats, btcUsdRate, action = 'buy') {
    const totalSats = tokenAmount * priceInSats;
    const totalBTC = totalSats / 1e8;
    const subtotalUSD = totalBTC * btcUsdRate;

    const platformFeeSats = Math.max(Math.floor(totalSats * PLATFORM_FEE), MIN_FEE_SATS);
    const networkFeeSats = Math.floor(totalSats * NETWORK_FEE);
    const totalFeesSats = platformFeeSats + networkFeeSats;

    const platformFeeUSD = (platformFeeSats / 1e8) * btcUsdRate;
    const networkFeeUSD = (networkFeeSats / 1e8) * btcUsdRate;
    const totalFeesUSD = platformFeeUSD + networkFeeUSD;

    const finalUSD = action === 'buy'
      ? subtotalUSD + totalFeesUSD
      : subtotalUSD - totalFeesUSD;

    const finalSats = action === 'buy'
      ? totalSats + totalFeesSats
      : totalSats - totalFeesSats;

    return {
      tokenAmount,
      priceInSats,
      totalSats,
      totalBTC,
      subtotalUSD,
      platformFeeSats,
      networkFeeSats,
      totalFeesSats,
      platformFeeUSD,
      networkFeeUSD,
      totalFeesUSD,
      finalUSD,
      finalSats,
      payoutWallet: PAYOUT_WALLET,
      feeRate: TOTAL_FEE_RATE,
      action
    };
  }

  // PSBT fee injection
  async function injectFeeOutput(psbtBase64, feeSats) {
    if (feeSats < DUST_THRESHOLD) {
      console.warn('Fee below dust threshold, skipping injection');
      return psbtBase64;
    }
    try {
      const res = await fetch('/api/inject-fee', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ psbt: psbtBase64, feeSats, payoutWallet: PAYOUT_WALLET })
      });
      if (!res.ok) throw new Error(`Fee injection failed: ${res.status}`);
      const data = await res.json();
      return data.psbt;
    } catch (e) {
      console.error('Error injecting fee output:', e);
      throw e;
    }
  }

  // Sign and broadcast
  async function routeAndBroadcast(tradeResult) {
    const { psbt, feeSats, payoutWallet, needsTransferInscription, transferInscriptionPsbt } = tradeResult;
    if (typeof window.unisat === 'undefined') throw new Error('UniSat wallet not available');

    if (needsTransferInscription && transferInscriptionPsbt) {
      const signedTransfer = await window.unisat.signPsbt(transferInscriptionPsbt, { autoFinalized: true });
      await window.unisat.pushPsbt(signedTransfer);
      await _sleep(2000); // wait for confirmation
    }

    if (!psbt) return 'pending-transfer-inscription';

    const psbtWithFee = await injectFeeOutput(psbt, feeSats);
    const signedPsbt = await window.unisat.signPsbt(psbtWithFee, { autoFinalized: true });
    const txid = await window.unisat.pushPsbt(signedPsbt);

    // Log transaction
    await _logTransaction({ txid, feeSats, payoutWallet, ...tradeResult }).catch(e => console.warn('Log failed:', e));
    return txid;
  }

  // Server payout (backend)
  async function serverSidePayout(feeSats, txMemo) {
    const res = await fetch('/api/payout', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ feeSats, payoutWallet: PAYOUT_WALLET, memo: txMemo })
    });
    if (!res.ok) throw new Error('Payout API error');
    return await res.json();
  }

  // Log transaction
  async function _logTransaction(payload) {
    await fetch('/api/tx-log', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ ...payload, payoutWallet: PAYOUT_WALLET, timestamp: new Date().toISOString(), platform: 'verifyvault.eth' })
    });
  }

  // Utility sleep
  function _sleep(ms) { return new Promise(r => setTimeout(r, ms)); }

  // Exported API
  return {
    calculate,
    injectFeeOutput,
    routeAndBroadcast,
    serverSidePayout,
    formatFeeSummary: (fees) => { /* your formatting code */ },
    PAYOUT_WALLET,
    PLATFORM_FEE,
    NETWORK_FEE,
    TOTAL_FEE_RATE
  };
})();