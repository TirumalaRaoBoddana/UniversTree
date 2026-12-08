import 'dart:ui';

enum InstitutionNodeGlyph {
  circle,
  cap,
  pillar,
}

class InstitutionNode {
  final String id;
  final Offset startPosition; // Initial scattered position (0.0 - 1.0)
  final Offset settledPosition; // Slightly converged position once connected
  final double baseRadius;
  final double depthOpacity;
  final double entranceDelay;
  final InstitutionNodeGlyph glyph;
  final int cluster; // 0: Top-Left, 1: Top-Right, 2: Bottom-Left, 3: Bottom-Right

  const InstitutionNode({
    required this.id,
    required this.startPosition,
    required this.settledPosition,
    required this.baseRadius,
    required this.depthOpacity,
    required this.entranceDelay,
    this.glyph = InstitutionNodeGlyph.circle,
    required this.cluster,
  });

  /// Kept for backward compatibility with existing tests
  Offset get normalizedPosition => settledPosition;
}

class NetworkEdge {
  final String sourceId;
  final String targetId;
  final Offset controlOffset; // Relative curve bend for organic tree-branch feel
  final int stage; // 1: local cluster, 2: regional branch, 3: root convergence
  final bool isPrimaryRoot;

  const NetworkEdge({
    required this.sourceId,
    required this.targetId,
    this.controlOffset = Offset.zero,
    required this.stage,
    this.isPrimaryRoot = false,
  });
}

class UniversTreeGraphData {
  UniversTreeGraphData._();

  static const List<InstitutionNode> nodes = [
    // Cluster 0: Upper-Left Academic Hub
    InstitutionNode(
      id: 'n1',
      startPosition: Offset(0.10, 0.12),
      settledPosition: Offset(0.13, 0.15),
      baseRadius: 3.5,
      depthOpacity: 0.65,
      entranceDelay: 0.02,
      cluster: 0,
    ),
    InstitutionNode(
      id: 'n2',
      startPosition: Offset(0.28, 0.09),
      settledPosition: Offset(0.29, 0.13),
      baseRadius: 5.0,
      depthOpacity: 0.90,
      entranceDelay: 0.08,
      glyph: InstitutionNodeGlyph.cap,
      cluster: 0,
    ),
    InstitutionNode(
      id: 'n3',
      startPosition: Offset(0.08, 0.29),
      settledPosition: Offset(0.12, 0.29),
      baseRadius: 4.2,
      depthOpacity: 0.75,
      entranceDelay: 0.14,
      cluster: 0,
    ),
    InstitutionNode(
      id: 'n4',
      startPosition: Offset(0.22, 0.24),
      settledPosition: Offset(0.25, 0.26),
      baseRadius: 6.0,
      depthOpacity: 0.95,
      entranceDelay: 0.05,
      glyph: InstitutionNodeGlyph.pillar,
      cluster: 0,
    ),

    // Cluster 1: Upper-Right Academic Hub
    InstitutionNode(
      id: 'n5',
      startPosition: Offset(0.72, 0.09),
      settledPosition: Offset(0.71, 0.13),
      baseRadius: 5.0,
      depthOpacity: 0.90,
      entranceDelay: 0.10,
      glyph: InstitutionNodeGlyph.pillar,
      cluster: 1,
    ),
    InstitutionNode(
      id: 'n6',
      startPosition: Offset(0.90, 0.13),
      settledPosition: Offset(0.87, 0.16),
      baseRadius: 3.5,
      depthOpacity: 0.65,
      entranceDelay: 0.18,
      cluster: 1,
    ),
    InstitutionNode(
      id: 'n7',
      startPosition: Offset(0.78, 0.24),
      settledPosition: Offset(0.75, 0.26),
      baseRadius: 6.0,
      depthOpacity: 0.95,
      entranceDelay: 0.06,
      glyph: InstitutionNodeGlyph.cap,
      cluster: 1,
    ),
    InstitutionNode(
      id: 'n8',
      startPosition: Offset(0.92, 0.30),
      settledPosition: Offset(0.88, 0.30),
      baseRadius: 4.0,
      depthOpacity: 0.75,
      entranceDelay: 0.22,
      cluster: 1,
    ),

    // Mid-wing Relay Nodes
    InstitutionNode(
      id: 'n9',
      startPosition: Offset(0.09, 0.48),
      settledPosition: Offset(0.14, 0.47),
      baseRadius: 4.8,
      depthOpacity: 0.85,
      entranceDelay: 0.16,
      glyph: InstitutionNodeGlyph.cap,
      cluster: 0,
    ),
    InstitutionNode(
      id: 'n10',
      startPosition: Offset(0.91, 0.48),
      settledPosition: Offset(0.86, 0.47),
      baseRadius: 4.8,
      depthOpacity: 0.85,
      entranceDelay: 0.19,
      glyph: InstitutionNodeGlyph.pillar,
      cluster: 1,
    ),

    // Cluster 2: Lower-Left Foundation Roots
    InstitutionNode(
      id: 'n11',
      startPosition: Offset(0.13, 0.69),
      settledPosition: Offset(0.17, 0.66),
      baseRadius: 5.0,
      depthOpacity: 0.88,
      entranceDelay: 0.20,
      cluster: 2,
    ),
    InstitutionNode(
      id: 'n12',
      startPosition: Offset(0.27, 0.80),
      settledPosition: Offset(0.30, 0.75),
      baseRadius: 6.2,
      depthOpacity: 0.95,
      entranceDelay: 0.12,
      glyph: InstitutionNodeGlyph.pillar,
      cluster: 2,
    ),
    InstitutionNode(
      id: 'n13',
      startPosition: Offset(0.09, 0.86),
      settledPosition: Offset(0.13, 0.83),
      baseRadius: 3.6,
      depthOpacity: 0.65,
      entranceDelay: 0.26,
      cluster: 2,
    ),

    // Cluster 3: Lower-Right Foundation Roots
    InstitutionNode(
      id: 'n14',
      startPosition: Offset(0.87, 0.69),
      settledPosition: Offset(0.83, 0.66),
      baseRadius: 5.0,
      depthOpacity: 0.88,
      entranceDelay: 0.21,
      glyph: InstitutionNodeGlyph.cap,
      cluster: 3,
    ),
    InstitutionNode(
      id: 'n15',
      startPosition: Offset(0.73, 0.80),
      settledPosition: Offset(0.70, 0.75),
      baseRadius: 6.2,
      depthOpacity: 0.95,
      entranceDelay: 0.14,
      cluster: 3,
    ),
    InstitutionNode(
      id: 'n16',
      startPosition: Offset(0.91, 0.86),
      settledPosition: Offset(0.87, 0.83),
      baseRadius: 3.6,
      depthOpacity: 0.65,
      entranceDelay: 0.28,
      cluster: 3,
    ),
  ];

  static const List<NetworkEdge> edges = [
    // Stage 1: Outer Twigs Connect into Regional Hubs
    NetworkEdge(
      sourceId: 'n1',
      targetId: 'n4',
      controlOffset: Offset(0.03, -0.02),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n2',
      targetId: 'n4',
      controlOffset: Offset(0.02, 0.03),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n3',
      targetId: 'n4',
      controlOffset: Offset(0.02, -0.03),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n6',
      targetId: 'n7',
      controlOffset: Offset(-0.03, -0.02),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n5',
      targetId: 'n7',
      controlOffset: Offset(-0.02, 0.03),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n8',
      targetId: 'n7',
      controlOffset: Offset(-0.02, -0.03),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n13',
      targetId: 'n11',
      controlOffset: Offset(-0.02, -0.03),
      stage: 1,
    ),
    NetworkEdge(
      sourceId: 'n16',
      targetId: 'n14',
      controlOffset: Offset(0.02, -0.03),
      stage: 1,
    ),

    // Stage 2: Regional Branches Sweep Along the Flanks
    NetworkEdge(
      sourceId: 'n4',
      targetId: 'n9',
      controlOffset: Offset(-0.05, 0.02),
      stage: 2,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n9',
      targetId: 'n11',
      controlOffset: Offset(-0.04, 0.02),
      stage: 2,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n11',
      targetId: 'n12',
      controlOffset: Offset(0.02, 0.04),
      stage: 2,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n7',
      targetId: 'n10',
      controlOffset: Offset(0.05, 0.02),
      stage: 2,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n10',
      targetId: 'n14',
      controlOffset: Offset(0.04, 0.02),
      stage: 2,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n14',
      targetId: 'n15',
      controlOffset: Offset(-0.02, 0.04),
      stage: 2,
      isPrimaryRoot: true,
    ),

    // Stage 3: Grand Canopy & Root Arches Uniting Left & Right Ecosystems
    NetworkEdge(
      sourceId: 'n2',
      targetId: 'n5',
      controlOffset: Offset(0.0, -0.06),
      stage: 3,
      isPrimaryRoot: true,
    ),
    NetworkEdge(
      sourceId: 'n12',
      targetId: 'n15',
      controlOffset: Offset(0.0, 0.06),
      stage: 3,
      isPrimaryRoot: true,
    ),
  ];

  static final Map<String, InstitutionNode> nodeMap = {
    for (final node in nodes) node.id: node,
  };
}