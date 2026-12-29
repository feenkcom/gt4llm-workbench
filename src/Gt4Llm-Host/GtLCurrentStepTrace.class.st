"
I am the step trace ({{gtClass:GtLStepTrace}}) of the step that runs in this process, or nil.

{{gtMethod:GtLStepTrace>>#during:}} sets me. A file write ({{gtClass:GtLAtomicFile}}), a delete ({{gtClass:GtLSafeDeletion}}) and a call to another image ({{gtClass:GtLTraceRemoteCall}}) add their entry to me, so the step that caused them shows them without passing its record down. Work forked inside a step does not inherit me, so what it does is not recorded.
"
Class {
	#name : 'GtLCurrentStepTrace',
	#superclass : 'DynamicVariable',
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}
