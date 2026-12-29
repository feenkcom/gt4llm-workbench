"
I plan Terminate held processes: the process the agent image's watchdog interrupted and the restored processes it suspended are terminated.

My kind is {{gtMethod:GtLOperationKind class>>#terminateHeldProcesses}}; my steps are those of {{gtClass:GtLHeldProcessesPlanner}}.
"
Class {
	#name : 'GtLTerminateHeldProcessesPlanner',
	#superclass : 'GtLHeldProcessesPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLTerminateHeldProcessesPlanner >> interruptedSource [
	^ GtLAgentImageStartup terminateInterruptedSource
]

{ #category : 'accessing' }
GtLTerminateHeldProcessesPlanner >> kindKey [
	^ #terminateHeldProcesses
]

{ #category : 'accessing' }
GtLTerminateHeldProcessesPlanner >> restoredProcessesSource [
	^ GtLAgentImageStartup terminateRestoredProcessesSource
]

{ #category : 'accessing' }
GtLTerminateHeldProcessesPlanner >> verb [
	^ 'terminate'
]
