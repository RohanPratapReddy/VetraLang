# `$std::loom` part 17: End-to-End Worked Application Blueprints (`$workflow` & `$example`)

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 17. End-to-End Worked Application Blueprints (`$workflow` & `$example`)

### 17.1 Blueprint A: Budgeted AI Agent, MCP Host, Meter Quota & Paged-KV Floor

Composes `LoomAgentMcpSessionHost`, `LoomAllocator`, `LoomMeterQuotaAccountant`, `LoomEgressDlpPolicyGuard`, and `LoomWorker`.

```vetra
$use: $std::loom::*;

@LoomAgentMcpSessionHostAttr(timeout_ms = 5000, emit_audit = true)
@LoomEgressDlpPolicyGuardAttr(timeout_ms = 500, emit_audit = true)
$fn: run_budgeted_agent(
    LoomAllocatorConfig alc_cfg,
    LoomAgentMcpSessionHostConfig agt_cfg,
    LoomMeterQuotaAccountantConfig mtr_cfg,
    AgentSessionSpec sess,
    McpTurnInput turn,
    Deadline req_dl,
    CancelToken stop_tok
) -> $handle[Result[TurnOutput, LoomError]] {
    $let kv_alc = LoomAllocator::new(alc_cfg, None)?;
    $let host = LoomAgentMcpSessionHost::new(agt_cfg, None)?;
    $let meter = LoomMeterQuotaAccountant::new(mtr_cfg, None)?;
    $let kv_blk = kv_alc.alloc_paged_kv_context(sess.seq_len, req_dl, stop_tok).await?;
    $let _quota_ok = meter.enforce_realtime_quota_cap(sess.tenant_id, kv_blk.tokens)?;
    $let lease = host.start_budgeted_session(sess, req_dl, stop_tok).await?;
    $let out = host.step_agent_turn(lease.session_id, turn, req_dl, stop_tok).await?;
    $ret Ok(out);
};
```

### 17.2 Blueprint B: Zero-Trust Multi-Region Edge Ingress, WireGuard Mesh, KMS & eBPF Sensor

Composes `LoomEdgeIngressXdsGateway`, `LoomLoadBalancer`, `LoomWireGuardMeshSidecar`, `LoomKmsHsmCeremonyVault`, and `LoomEbpfRuntimeSensor`.

```vetra
$use: $std::loom::*;

@LoomEdgeIngressXdsGatewayAttr(timeout_ms = 1000, emit_audit = true)
@LoomWireGuardMeshSidecarAttr(timeout_ms = 500, emit_audit = true)
$fn: handle_zero_trust_ingress(
    LoomEdgeIngressXdsGatewayConfig edge_cfg,
    LoomKmsHsmCeremonyVaultConfig kms_cfg,
    LoomLoadBalancerConfig lb_cfg,
    RouteSnapshotDelta delta,
    DekWrapReq dek_req,
    TargetQuery q,
    Deadline dl,
    CancelToken ct
) -> $handle[Result[RouteDecision, LoomError]] {
    $let gw = LoomEdgeIngressXdsGateway::new(edge_cfg, None)?;
    $let kms = LoomKmsHsmCeremonyVault::new(kms_cfg, None)?;
    $let lb = LoomLoadBalancer::new(lb_cfg, None)?;
    $let _sync = gw.sync_route_snapshot_delta(delta, dl, ct).await?;
    $let _dek = kms.generate_or_rewrap_dek(dek_req, dl, ct).await?;
    $let picked = lb.select_target(q)?;
    $ret Ok(picked);
};
```

### 17.3 Blueprint C: Linearizable Consensus, Durable Saga, WAL Store & Billing Ledger

Composes `LoomConsensusMembership`, `LoomWorkflowSagaEngine`, `LoomWalCacheStore`, and `LoomCommercialBillingLedger`.

```vetra
$use: $std::loom::*;

@LoomConsensusMembershipAttr(timeout_ms = 3000, emit_audit = true)
@LoomWorkflowSagaEngineAttr(timeout_ms = 10000, emit_audit = true)
$fn: execute_transfer_saga(
    LoomConsensusMembershipConfig con_cfg,
    LoomWalCacheStoreConfig sto_cfg,
    LoomWorkflowSagaEngineConfig wfl_cfg,
    SagaRunSpec run_spec,
    Bytes cmd,
    Deadline dl,
    CancelToken ct
) -> $handle[Result[SagaReceipt, LoomError]] {
    $let raft = LoomConsensusMembership::new(con_cfg, None)?;
    $let wal = LoomWalCacheStore::new(sto_cfg, None)?;
    $let saga = LoomWorkflowSagaEngine::new(wfl_cfg, None)?;
    $let _commit_idx = raft.propose_fenced_command(cmd, dl, ct).await?;
    $let _lsn = wal.write_ordered_put(run_spec.idempotency_key, cmd, dl, ct).await?;
    $let rcpt = saga.start_idempotent_run(run_spec, dl, ct).await?;
    $ret Ok(rcpt);
};
```

### 17.4 Blueprint D: Immutable Backup Vault, Restore Verification Drill, Main/Sub Failover & Audit

Composes `LoomBackupVaultArchive`, `LoomFleetMainSubMirrorPlane`, `LoomComplianceAuditCmdbEngine`, and `LoomUniversalFoundation`.

```vetra
$use: $std::loom::*;

@LoomBackupVaultArchiveAttr(timeout_ms = 60000, emit_audit = true)
$fn: run_nightly_dr_drill(
    LoomBackupVaultArchiveConfig bkv_cfg,
    LoomComplianceAuditCmdbEngineConfig aud_cfg,
    BackupPullWindowSpec win,
    ArtifactPullReq req,
    Deadline dl,
    CancelToken ct
) -> $handle[Result[VerifyReport, LoomError]] {
    $let bkv = LoomBackupVaultArchive::new(bkv_cfg, None)?;
    $let aud = LoomComplianceAuditCmdbEngine::new(aud_cfg, None)?;
    $let _w = bkv.open_or_close_pull_window(win, dl, ct).await?;
    $let _rcpt = bkv.pull_artifact_emit_receipt(req, dl, ct).await?;
    $let rep = bkv.verify_vault_and_drill_restore(req.vault_id, dl, ct).await?;
    $let _head = aud.checkpoint_merkle_signed_head(rep.merkle_root, dl, ct).await?;
    $ret Ok(rep);
};
```

