"
I am a hook action for examples that closes the control channel to the work session's image while an operation runs, as a dropped connection would.

{{gtClass:GtLExampleChannelClosingHook}} answers me before a stop, so a Stop loses its channel after admission, between its plan and its save; see {{gtMethod:GtLImageStopPlannerExamples>>#aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning}}.
"
Class {
	#name : 'GtLExampleCloseChannelAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleCloseChannelAction class >> jsonType [
	^ 'example.closeChannel'
]

{ #category : 'accessing' }
GtLExampleCloseChannelAction >> label [
	^ 'Close the control channel (example)'
]

{ #category : 'running' }
GtLExampleCloseChannelAction >> performIn: aContext [
	(self workSessionIn: aContext) imageController controlChannel close.
	aContext message: 'closed'
]
