"
I am a scheduler for examples that runs an operation at once, in the caller's process.

I stand for the {{gtClass:GtLBackgroundScheduler}}, which forks each operation: with me {{gtMethod:GtLSynchronousScheduler>>#schedule:}} runs it to its end before it answers, so an example checks its result on the next line, and background work (a probe) runs in the caller too ({{gtMethod:GtLOperationScheduler>>#newProcessFor:named:priority:}} answers nil). I am the scheduler of the examples' fake environment ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}), so most workbench examples run with me; GtLWorkbenchStartExamples and GtLWorkbenchLifecycleExamples set me again after another scheduler, and GtLWorkbenchOperationExamples checks that I fork no background process. {{gtClass:GtLRecordingScheduler}} subclasses me.
"
Class {
	#name : 'GtLSynchronousScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'scheduling' }
GtLSynchronousScheduler >> schedule: anOperation [
	anOperation run
]
