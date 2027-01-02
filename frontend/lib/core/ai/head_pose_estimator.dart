import 'dart:math' as math;
import 'dart:ui';

/// Estimation de pose de tête par PnP (Perspective-n-Point).
///
/// Correspondance entre un modèle 3D anthropométrique (repères MediaPipe Face
/// Mesh) et des points 2D projetés :
///   [u, v, 1]ᵗ = A · [R | t] · [Xw, Yw, Zw, 1]ᵗ
///
/// `A` est la matrice intrinsèque caméra. L'extraction des angles
/// pitch/yaw/roll depuis R donne la pose de la tête (~1° de précision).
class HeadPoseEstimator {
  HeadPoseEstimator({required this.focalLengthPixels, required this.principalPoint});

  final double focalLengthPixels;
  final Offset principalPoint;

  /// Matrice intrinsèque caméra (modèle sténopé, sans skew).
  List<List<double>> intrinsicMatrix() => [
        [focalLengthPixels, 0, principalPoint.dx],
        [0, focalLengthPixels, principalPoint.dy],
        [0, 0, 1],
      ];

  /// Projette un point 3D via A·[R|t] et retourne les coordonnées image (u,v).
  static Offset project(
    List<double> world,
    List<List<double>> rotation,
    List<double> translation,
    List<List<double>> intrinsics,
  ) {
    final xw = world[0], yw = world[1], zw = world[2];
    final xc = rotation[0][0] * xw + rotation[0][1] * yw + rotation[0][2] * zw + translation[0];
    final yc = rotation[1][0] * xw + rotation[1][1] * yw + rotation[1][2] * zw + translation[1];
    final zc = rotation[2][0] * xw + rotation[2][1] * yw + rotation[2][2] * zw + translation[2];
    if (zc.abs() < 1e-12) {
      throw StateError('Point derrière le plan caméra (zc ≈ 0)');
    }
    final u = (intrinsics[0][0] * xc + intrinsics[0][2] * zc) / zc;
    final v = (intrinsics[1][1] * yc + intrinsics[1][2] * zc) / zc;
    return Offset(u, v);
  }

  /// Résout la pose (R, t) par DLT : P (matrice 3×4 de projection homogène,
  /// intrinsèques incluses) minimise ‖rows·P‖² sous ‖P‖=1, calculé par
  /// itération inverse sur la matrice normale rowsᵀ·rows.
  static (List<List<double>>, List<double>) solvePnP({
    required List<List<double>> worldPoints,
    required List<Offset> imagePoints,
    required List<List<double>> intrinsics,
  }) {
    if (worldPoints.length != imagePoints.length || worldPoints.length < 4) {
      throw StateError('PnP : au moins 4 correspondances 2D-3D requises');
    }
    // DLT : pour chaque correspondance (X=[x,y,z,1], u, v) :
    //   u·(P₃·X) − (P₁·X) = 0 ; v·(P₃·X) − (P₂·X) = 0.
    final rows = <List<double>>[];
    for (var i = 0; i < worldPoints.length; i++) {
      final X = [worldPoints[i][0], worldPoints[i][1], worldPoints[i][2], 1.0];
      final u = imagePoints[i].dx;
      final v = imagePoints[i].dy;
      final rowU = List<double>.filled(12, 0);
      final rowV = List<double>.filled(12, 0);
      for (var j = 0; j < 4; j++) {
        rowU[j] = -X[j]; // -P₁·X (cols 0-3)
        rowU[8 + j] = u * X[j]; // +u·P₃·X (cols 8-11)
        rowV[4 + j] = -X[j]; // -P₂·X (cols 4-7)
        rowV[8 + j] = v * X[j]; // +v·P₃·X (cols 8-11)
      }
      rows.add(rowU);
      rows.add(rowV);
    }

    final p = _smallestSingularVector(rows);
    // P = A·[R|t] ; on récupère [R|t] = A⁻¹·P.
    final fx = intrinsics[0][0], fy = intrinsics[1][1];
    final cx = intrinsics[0][2], cy = intrinsics[1][2];
    final invA = [
      [1.0 / fx, 0.0, -cx / fx],
      [0.0, 1.0 / fy, -cy / fy],
      [0.0, 0.0, 1.0],
    ];
    final pMat = List.generate(3, (i) => List.generate(4, (j) => p[i * 4 + j]));
    final rt = _matrixMul3x4(invA, pMat);
    final rot = List.generate(3, (i) => List.generate(3, (j) => rt[i][j]));
    final trans = List.generate(3, (i) => rt[i][3]);
    return (_orthonormalize(rot), trans);
  }

  static List<List<double>> _matrixMul3x4(List<List<double>> a, List<List<double>> b) {
    final out = List.generate(3, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 4; j++) {
        for (var k = 0; k < 3; k++) {
          out[i][j] += a[i][k] * b[k][j];
        }
      }
    }
    return out;
  }

  static List<double> _smallestSingularVector(List<List<double>> rows) {
    const n = 12;
    final ata = List.generate(n, (_) => List.filled(n, 0.0));
    for (final row in rows) {
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          ata[i][j] += row[i] * row[j];
        }
      }
    }
    var v = List.generate(n, (i) => 1.0 + (i % 3) * 0.01);
    for (var iter = 0; iter < 80; iter++) {
      final next = _solveLinear(ata, v);
      final norm = math.sqrt(next.fold(0.0, (acc, e) => acc + e * e));
      if (norm < 1e-12) break;
      v = next.map((e) => e / norm).toList();
    }
    return v;
  }

  static List<double> _solveLinear(List<List<double>> a, List<double> b) {
    final n = b.length;
    final m = List.generate(n, (i) => [...a[i], b[i]]);
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var row = col + 1; row < n; row++) {
        if (m[row][col].abs() > m[pivot][col].abs()) pivot = row;
      }
      final tmp = m[col];
      m[col] = m[pivot];
      m[pivot] = tmp;
      final div = m[col][col];
      if (div.abs() < 1e-12) return b;
      for (var k = col; k <= n; k++) {
        m[col][k] /= div;
      }
      for (var row = 0; row < n; row++) {
        if (row == col) continue;
        final factor = m[row][col];
        for (var k = col; k <= n; k++) {
          m[row][k] -= factor * m[col][k];
        }
      }
    }
    return List.generate(n, (i) => m[i][n]);
  }

  /// Orthonormalise R par décomposition polaire (SVD via Jacobi).
  static List<List<double>> _orthonormalize(List<List<double>> r) {
    // Valeurs propres de Rᵀ·R.
    final symmetric = List.generate(3, (i) => List.generate(3, (j) {
      var sum = 0.0;
      for (var k = 0; k < 3; k++) {
        sum += r[k][i] * r[k][j];
      }
      return sum;
    }));
    final (lambda, v) = _jacobi3x3(symmetric);
    // U = R·V·Σ⁻¹
    final u = List.generate(3, (_) => List.filled(3, 0.0));
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        var sum = 0.0;
        for (var k = 0; k < 3; k++) {
          final sigma = math.sqrt(lambda[k].abs());
          if (sigma < 1e-12) continue;
          sum += r[i][k] * v[k][j] / sigma;
        }
        u[i][j] = sum;
      }
    }
    // R = U·Vᵀ
    final res = List.generate(3, (_) => List.filled(3, 0.0));
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        for (var k = 0; k < 3; k++) {
          res[i][j] += u[i][k] * v[j][k];
        }
      }
    }
    // Déterminant = +1 pour une rotation propre.
    final det = res[0][0] * (res[1][1] * res[2][2] - res[1][2] * res[2][1]) -
        res[0][1] * (res[1][0] * res[2][2] - res[1][2] * res[2][0]) +
        res[0][2] * (res[1][0] * res[2][1] - res[1][1] * res[2][0]);
    if (det < 0) {
      for (var j = 0; j < 3; j++) {
        res[2][j] = -res[2][j];
      }
    }
    return res;
  }

  static (List<double>, List<List<double>>) _jacobi3x3(List<List<double>> a) {
    var m = List.generate(3, (i) => [...a[i]]);
    var v = List.generate(3, (i) => List.generate(3, (j) => i == j ? 1.0 : 0.0));
    for (var sweep = 0; sweep < 50; sweep++) {
      var off = 0.0;
      for (var i = 0; i < 3; i++) {
        for (var j = i + 1; j < 3; j++) {
          off += m[i][j] * m[i][j];
        }
      }
      if (off < 1e-18) break;
      for (var p = 0; p < 3; p++) {
        for (var q = p + 1; q < 3; q++) {
          if (m[p][q].abs() < 1e-18) continue;
          final theta = (m[q][q] - m[p][p]) / (2 * m[p][q]);
          final t = theta.sign * (1.0 / (theta.abs() + math.sqrt(1 + theta * theta)));
          final c = 1.0 / math.sqrt(1 + t * t);
          final s = t * c;
          for (var k = 0; k < 3; k++) {
            final mkp = m[k][p], mkq = m[k][q];
            m[k][p] = c * mkp - s * mkq;
            m[k][q] = s * mkp + c * mkq;
          }
          for (var k = 0; k < 3; k++) {
            final mpk = m[p][k], mqk = m[q][k];
            m[p][k] = c * mpk - s * mqk;
            m[q][k] = s * mpk + c * mqk;
          }
          for (var k = 0; k < 3; k++) {
            final vkp = v[k][p], vkq = v[k][q];
            v[k][p] = c * vkp - s * vkq;
            v[k][q] = s * vkp + c * vkq;
          }
        }
      }
    }
    return (List.generate(3, (i) => m[i][i]), v);
  }

  /// Extrait les angles d'Euler (pitch, yaw, roll) en degrés depuis R.
  static HeadEulerAngles toEuler(List<List<double>> r) {
    final pitch = math.asin(math.max(-1.0, math.min(1.0, r[2][0]))) * 180 / math.pi;
    final yaw = math.atan2(-r[2][1], r[2][2]) * 180 / math.pi;
    final roll = math.atan2(-r[1][0], r[0][0]) * 180 / math.pi;
    return HeadEulerAngles(pitch: pitch, yaw: yaw, roll: roll);
  }
}

class HeadEulerAngles {
  final double pitch;
  final double yaw;
  final double roll;

  const HeadEulerAngles({required this.pitch, required this.yaw, required this.roll});
}
