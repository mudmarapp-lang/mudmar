const fs = require('fs');
const path = 'c:/Users/shady atef/Documents/projects/Growth World/growth_world_app/lib/features/admin/data/models/admin_models.dart';
const buf = fs.readFileSync(path);

const textUtf8 = buf.toString('utf8');
const searchStr = '      bannerEn: banner?[\'en\'],\r\n    );\r\n  }\r\n}';
let idx = textUtf8.indexOf(searchStr);

if (idx === -1) {
  const searchStr2 = '      bannerEn: banner?[\'en\'],\n    );\n  }\n}';
  idx = textUtf8.indexOf(searchStr2);
  if (idx !== -1) {
     idx += Buffer.byteLength(searchStr2, 'utf8');
  }
} else {
  idx += Buffer.byteLength(searchStr, 'utf8');
}

if (idx !== -1) {
  const cleanBuf = buf.subarray(0, idx);
  
  const auditStr = `

class AdminAuditRow {
  final String id;
  final String actorId;
  final String action;
  final String targetType;
  final String targetId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  AdminAuditRow({
    required this.id,
    required this.actorId,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.metadata,
    required this.createdAt,
  });

  factory AdminAuditRow.fromJson(Map<String, dynamic> json) {
    return AdminAuditRow(
      id: json['_id'] ?? '',
      actorId: json['actorId'] ?? '',
      action: json['action'] ?? '',
      targetType: json['targetType'] ?? '',
      targetId: json['targetId'] ?? '',
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}
`;
  
  const finalBuf = Buffer.concat([cleanBuf, Buffer.from(auditStr, 'utf8')]);
  fs.writeFileSync(path, finalBuf);
  console.log('Fixed successfully');
} else {
  console.log('Could not find anchor');
}
