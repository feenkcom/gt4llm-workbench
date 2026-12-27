"
I plan Debug of a failed startup: one step reads which startup step of the agent image failed, with its message and stack ({{gtClass:GtLReadStartupFailureAction}}).

My kind is {{gtMethod:GtLOperationKind class>>#debugStartup}}, for a work session whose startup failed. My plan is read-only: it changes nothing, is admitted beside another operation of the work session and counts in no epoch. It reads no fact, so its basis is empty; the step reads the image's status file when it runs.
"
Class {
	#name : 'GtLDebugStartupPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLDebugStartupPlanner class >> isReadOnly [
	^ true
]

{ #category : 'planning' }
GtLDebugStartupPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	aPlan add: GtLReadStartupFailureAction new.
	^ aPlan
]

{ #category : 'accessing' }
GtLDebugStartupPlanner >> kindKey [
	^ #debugStartup
]
