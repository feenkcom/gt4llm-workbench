"
I am the step record of the step that runs in this process, or nil.

{{gtMethod:GtLStepRecord>>#during:}} sets me. A file write ({{gtClass:GtLAtomicFile}}), a delete ({{gtClass:GtLSafeDeletion}}) and a consumer's calls add their entry to me, so the step that caused them shows them without passing its record down. Work forked inside a step does not inherit me.
"
Class {
	#name : 'GtLCurrentStepRecord',
	#superclass : 'DynamicVariable',
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}
