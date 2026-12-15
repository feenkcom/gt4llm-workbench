"
I am the step record of the step running in this process, or nil. A file write (GtLAtomicFile) and a remote call (GtLControlChannel) add their entry to me, so the step that caused them shows them without passing the step down. Work forked inside a step does not inherit me.
"
Class {
	#name : 'GtLCurrentStepRecord',
	#superclass : 'DynamicVariable',
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}
