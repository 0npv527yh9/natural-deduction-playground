val format_type : Kernel.ty -> string

val format_theorem :
  name:string -> atoms:string list -> goal:Kernel.ty -> string

val format_term :
  context:Kernel.context -> Kernel.term -> (string, Kernel.error) result
(** Preserve the original binder names. Assumes valid identifiers and that each
    variable refers to the most recent binding of its name. *)
