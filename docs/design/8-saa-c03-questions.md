# SAA-C03 の問題追加

Issue: #8

## 概要

2つ目の試験として AWS Certified Solutions Architect – Associate（試験ID `aws-saa-c03`）を追加する。4章14節、4択130問、日本語と英語。

- アプリのコードは変えない。データ（JSON）、`pubspec.yaml` の `assets`、テスト、文書だけを変える。
- 試験が2つになるので、#7 で作った試験の切り替えと、初回起動時の試験選択画面が利用者に見えるようになる。
- 対象外: 複数選択の問題、模擬試験。

## 画面・操作

新しい画面はない。[7-exam-switching.md](7-exam-switching.md) の動きがそのまま有効になる。

- すでに学習データがある人には、今までどおりクラウドプラクティショナーが開き、ホームに試験名（切り替えの入口）が増える。
- 初めて使う人には、起動時に試験選択画面が出る。並びは `exams.json` の順（CLF-C02、SAA-C03）。

## データ

### ファイル

```
client/assets/content/aws-saa-c03/
├── exam.json
├── questions-secure.json            # 1章 39問
├── questions-resilient.json         # 2章 34問
├── questions-high-performing.json   # 3章 31問
└── questions-cost-optimized.json    # 4章 26問
```

問題ファイルは章ごとに分け、`exam.json` の `questionFiles` に章の順で並べる。1ファイルにすると差分が読みにくいため。形式は [data-design.md](../data-design.md) の2章のまま。

### 章と節

公式試験ガイド 1.1版（2026-10-29）の4分野、14タスクに対応させる。

| 章ID | 章 | 配点 | 問題数 |
|---|---|---|---|
| `secure-architectures` | セキュアなアーキテクチャの設計 | 30 | 39 |
| `resilient-architectures` | 弾力性に優れたアーキテクチャの設計 | 26 | 34 |
| `high-performing-architectures` | 高性能なアーキテクチャの設計 | 24 | 31 |
| `cost-optimized-architectures` | コストを最適化したアーキテクチャの設計 | 20 | 26 |

| 節 | 節ID | 名称 | 公式タスク | 問題数 | 問題ID |
|---|---|---|---|---|---|
| 1-1 | `access-control` | アクセス管理 | 1.1 | 13 | q0001–q0013 |
| 1-2 | `workload-security` | ワークロードの保護 | 1.2 | 13 | q0014–q0026 |
| 1-3 | `data-security` | データの保護 | 1.3 | 13 | q0027–q0039 |
| 2-1 | `loose-coupling` | 疎結合とスケーリング | 2.1 | 17 | q0040–q0056 |
| 2-2 | `high-availability` | 高可用性と耐障害性 | 2.2 | 17 | q0057–q0073 |
| 3-1 | `storage-performance` | ストレージの性能 | 3.1 | 6 | q0074–q0079 |
| 3-2 | `compute-performance` | コンピューティングの性能 | 3.2 | 7 | q0080–q0086 |
| 3-3 | `database-performance` | データベースの性能 | 3.3 | 6 | q0087–q0092 |
| 3-4 | `network-performance` | ネットワークの性能 | 3.4 | 6 | q0093–q0098 |
| 3-5 | `data-ingestion` | データの取り込みと変換 | 3.5 | 6 | q0099–q0104 |
| 4-1 | `storage-cost` | ストレージのコスト | 4.1 | 7 | q0105–q0111 |
| 4-2 | `compute-cost` | コンピューティングのコスト | 4.2 | 7 | q0112–q0118 |
| 4-3 | `database-cost` | データベースのコスト | 4.3 | 6 | q0119–q0124 |
| 4-4 | `network-cost` | ネットワークのコスト | 4.4 | 6 | q0125–q0130 |

どの節にも6問以上ある。1回の演習は最大10問なので、13問と17問の節は解くたびに出る問題が変わる。

### 出題テーマ

| 節 | テーマ（問題IDの順） |
|---|---|
| 1-1 | ルートユーザーの保護 / EC2 のロール / クロスアカウントのロール / 第三者への外部ID / SCP でのリージョン制限 / Control Tower / IAM Identity Center と AD / 明示的な拒否 / アクセス許可の境界 / 組織単位のバケットポリシー / ABAC / IAM Access Analyzer / RDS の責任共有 |
| 1-2 | セキュリティグループの参照 / ネットワークACLでの拒否 / エフェメラルポート / Network Firewall のドメイン制限 / インターフェイスエンドポイント / WAF のカウントモード / Shield Advanced / Parameter Store から Secrets Manager への移行 / Cognito / GuardDuty / Session Manager / Direct Connect 上の VPN / CloudFront の OAC |
| 1-3 | カスタマーマネージドキー / 暗号化スナップショットの共有 / ACM の自動更新 / CloudFront の証明書のリージョン / S3 Object Lock / S3 バージョニング / Macie / 既存 RDS の暗号化 / CloudHSM / TLS の強制 / AWS Backup Vault Lock / KMS のキーローテーション / S3 ブロックパブリックアクセス |
| 2-1 | SQS とワーカーのスケーリング / SNS のファンアウト / SQS FIFO / 可視性タイムアウト / デッドレターキュー / EventBridge / Step Functions / セッションの外部化 / サーバーレスAPI / Fargate / EKS のマネージド型ノードグループ / ALB のパスルーティング / リードレプリカ / CloudFront / Amazon MQ / Transfer Family / Comprehend |
| 2-2 | RDS マルチAZ / ALB と Auto Scaling のヘルスチェック / AZごとの NAT ゲートウェイ / パイロットライト / ウォームスタンバイ / バックアップと復元 / アクティブ/アクティブ / Aurora Global Database / Route 53 フェイルオーバー / RDS Proxy / S3 レプリケーション / 静的安定性 / イミュータブルな更新 / DRリージョンのクォータ / X-Ray / DynamoDB の PITR / 変更できない単一サーバーの自動復旧 |
| 3-1 | io2 Block Express / FSx for Lustre / FSx for Windows File Server / Transfer Acceleration / EFS / S3 File Gateway |
| 3-2 | ターゲット追跡 / スケジュールと予測スケーリング / クラスタープレイスメントグループ / Lambda のメモリ / AWS Batch / プロビジョンド同時実行 / メモリ最適化インスタンス |
| 3-3 | ElastiCache / DAX / パーティションキー / Aurora レプリカの自動スケーリング / Neptune / Lambda と RDS Proxy |
| 3-4 | Global Accelerator / レイテンシールーティング / NLB / Transit Gateway / PrivateLink / Direct Connect |
| 3-5 | Kinesis Data Streams / Data Firehose の形式変換 / Glue / Lake Formation / DataSync / Athena とダッシュボード |
| 4-1 | Intelligent-Tiering / ライフサイクル / One Zone-IA / スループット最適化 HDD / リクエスタ支払い / gp2 から gp3 / 非現行バージョンの削除 |
| 4-2 | スポットインスタンス / Compute Savings Plans / Lambda への置き換え / 夜間停止 / Compute Optimizer / 休止 / コスト配分タグ |
| 4-3 | Aurora Serverless v2 / DynamoDB オンデマンド / TTL / リザーブドDBインスタンス / Oracle からの移行 / 使わない DB のスナップショット |
| 4-4 | NAT を通らない S3 通信 / 開発環境の NAT ゲートウェイ / VPC ピアリング / CloudFront の料金クラス / VPN と Direct Connect / API のスロットリング |

### 問題の作り方

- 状況、要件、制約を2〜4文で示し、条件をすべて満たす構成を1つ選ばせる。決め手になる条件（運用の手間が最小、変更できない、など）を必ず本文に書く。
- 誤答は「動くが条件を満たさない」構成を中心にし、どの条件を満たさないかを選択肢の解説に書く。
- 選択肢は表示のたびにシャッフルされるので、解説で「a」「1番目」のように位置を指さない。
- 正答だけが長い、詳しい、という手がかりを作らない。
- 変わりやすい値（料金、上限値）は、正答の決め手にしない。
- 公式試験ガイドで対象外とされたサービスを正答にしない。
- 問題はオリジナルで作る。実試験の再現や流出問題集の転用はしない。
- 正答と状況がどちらも近い問題は作らない。同じサービスを2問で扱うときは、問う観点か結論を変える（例: RDS Proxy は、フェイルオーバーの影響と、Lambda の接続数の上限）。CLF-C02 にある問題と同じサービスを扱うときは、構成や条件の比較まで問う。

### 照合

全問について、参照URLの公式ドキュメントの本文を取得し、正答と解説の根拠になる記述があることを確かめる。誤答の解説（390件）も、サービスの仕様や料金を述べるものは公式ドキュメントと照合する。問題文の条件だけから言えるもの（手作業が残る、など）は、問題文と矛盾しないことを確かめる。新しい機能の追加で誤答が成り立つようになっていないかも見る。参照URLは、リダイレクトなしで HTTP 200 を返すものだけを使う。人による確認は必須にしない。

## クラス・Provider の構成

変更なし。

## エラー時の動き

変更なし。データの誤りはデータ検証テストで見つける。

## テスト観点

| ファイル | 観点 |
|---|---|
| `test/data/sample_content_test.dart` | SAA-C03 が4章・14節で、節ごとの問題数が上の表と一致する |
| `test/data/content_validation_test.dart` | 既存の検証を SAA-C03 にも適用する（`exams.json` から自動で対象になる）。選択肢が4件であることは、両方の試験で確かめる |
| 手動 | 本物のデータで、初回の試験選択、切り替え、SAA-C03 の出題から結果までを日英で確認する |
