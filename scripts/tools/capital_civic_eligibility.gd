extends RefCounted
## Preview-only reciprocal civic duty check. No campaign activation or new lease.
const Smith=preload("res://scripts/core/smith_order_review.gd")
const Tools=preload("res://scripts/core/worker_tool_review.gd")

static func enabled()->bool:
	return "--whole-day-party-recovery-review" in OS.get_cmdline_user_args()

static func refusal(state,u,kind:String)->String:
	if not enabled():
		return ""
	if not is_instance_valid(u) or u.is_dead or u.is_wounded or u.is_child or u.is_leader or u.is_player_controlled or u.is_out_of_commission():
		return "Resident unavailable."
	if u.has_meta("personal_party_duty") or u.has_meta("party_id"):
		return "Personal party duty."
	if u.has_meta("capital_guard_duty") or u.has_meta("capital_ground_duty"):
		return "Existing civic duty."
	if u.travel_group_id>=0 or not u.scout_task.is_empty() or not u.assigned_outpost_id.is_empty() or u.has_meta("hunt_review_member") or u.has_meta("hunt_review_retreat") or u.bonded_mount_id>0 or u._mounted:
		return "Existing travel, mount or hunting duty."
	var order:=Smith.order(state)
	if Smith.enabled() and Smith.pending(state) and (int(order.get("worker",0))==u.unit_id or int(order.get("target",0))==u.unit_id):
		return "Paid smith order."
	var tool:=Tools.row(state)
	if Tools.enabled() and int(tool.get("worker",0))==u.unit_id and int(tool.get("service_id",0))>0:
		return "Paid tool service."
	# Existing preview shelter can interrupt an ordinary carrying route; do not
	# reassign a paid service, hunt carrier, personal party or expedition.
	if kind!="SHELTER" and (u._carry_amount>0.0 or not u._porter_cargo.is_empty() or u._porter_returning or is_instance_valid(u.carried_child)):
		return "Existing delivery or care."
	return ""
