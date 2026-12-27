"
I am a lifecycle hook for examples whose action before a stop closes the image's control channel.

At `#beforeStop` I answer a {{gtClass:GtLExampleCloseChannelAction}}, so a Stop loses its channel after it was admitted, between its plan and its save. Used by {{gtMethod:GtLImageStopPlannerExamples>>#aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning}}.
"
Class {
	#name : 'GtLExampleChannelClosingHook',
	#superclass : 'GtLLifecycleHook',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleChannelClosingHook class >> jsonType [
	^ 'example.channelClosingHook'
]

{ #category : 'actions' }
GtLExampleChannelClosingHook >> actionsAt: aPoint for: aWorkSession [
	aPoint = #beforeStop ifTrue: [ ^ {GtLExampleCloseChannelAction new} ].
	^ #()
]

{ #category : 'accessing' }
GtLExampleChannelClosingHook >> label [
	^ 'channel closing hook (example)'
]
