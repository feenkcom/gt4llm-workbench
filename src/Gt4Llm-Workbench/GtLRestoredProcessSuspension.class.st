"
I am the plan of Suspend the restored processes: the image's startup run suspends the processes that were running evaluated code when the image was saved and that its snapshot brought back. They stay in the image, held for Resume or Terminate in the work session's Processes view, so nothing is lost.
"
Class {
	#name : 'GtLRestoredProcessSuspension',
	#superclass : 'GtLWorkSessionPlan',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'steps' }
GtLRestoredProcessSuspension >> addSuspendStepsTo: anOperation [
	(anOperation
		addStep: 'Suspend the processes the snapshot brought back'
		do: [ :aStep | self suspendIn: aStep ])
		intent: 'asks the image through its control channel to suspend the processes that were running evaluated code when it was saved; they stay in the image, held for Resume or Terminate in the Processes view, so nothing is lost'
]

{ #category : 'steps' }
GtLRestoredProcessSuspension >> suspendIn: aStep [
	| aResult |
	aResult := workSession evaluateOnTheStartupRun: 'suspendRestoredProcesses'.
	aResult isSuccess
		ifFalse: [ ^ self error: 'the image did not suspend them: ' , aResult errorText ].
	aStep message: aResult value asString
]
