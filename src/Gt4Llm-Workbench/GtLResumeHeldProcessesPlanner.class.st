"
I plan Resume held processes: the process the agent image's watchdog interrupted and the restored processes it suspended run again.

My kind is {{gtMethod:GtLOperationKind class>>#resumeHeldProcesses}}; my steps are those of {{gtClass:GtLHeldProcessesPlanner}}.
"
Class {
	#name : 'GtLResumeHeldProcessesPlanner',
	#superclass : 'GtLHeldProcessesPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLResumeHeldProcessesPlanner >> interruptedSource [
	^ GtLAgentImageStartup resumeInterruptedSource
]

{ #category : 'accessing' }
GtLResumeHeldProcessesPlanner >> kindKey [
	^ #resumeHeldProcesses
]

{ #category : 'accessing' }
GtLResumeHeldProcessesPlanner >> restoredProcessesSource [
	^ GtLAgentImageStartup resumeRestoredProcessesSource
]

{ #category : 'accessing' }
GtLResumeHeldProcessesPlanner >> verb [
	^ 'resume'
]
