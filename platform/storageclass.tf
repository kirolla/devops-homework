# ============================================================================
# StorageClass gp3-csi — default StorageClass for EBS CSI Driver
# Needed by Jenkins persistence (modules/jenkins/values.yaml: storageClass: gp3-csi)
# ============================================================================

resource "kubernetes_storage_class_v1" "gp3_csi" {
  metadata {
    name = "gp3-csi"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true
  reclaim_policy         = "Delete"

  parameters = {
    type      = "gp3"
    encrypted = "true"
    fsType    = "ext4"
  }
}
