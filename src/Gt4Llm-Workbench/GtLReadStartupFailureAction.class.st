"
I am the step of Debug that reads the failed startup step of a work session's image from `startup-status.json`: its label, message and stack.

My check is impossible when the image wrote no `startup-status.json`. I change nothing, and nothing in the image. {{gtClass:GtLDebugStartupPlanner}} adds me.
"
Class {
	#name : 'GtLReadStartupFailureAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLReadStartupFailureAction class >> jsonType [
	^ 'image.readStartupFailure'
]

{ #category : 'running' }
GtLReadStartupFailureAction >> checkIn: aContext [
	((self workSessionIn: aContext) directory / GtLStartupStatus fileName) exists
		ifFalse: [ ^ GtLCheckResult impossible: 'the image wrote no ' , GtLStartupStatus fileName ].
	^ GtLCheckResult needed: 'reads ' , GtLStartupStatus fileName
]

{ #category : 'accessing' }
GtLReadStartupFailureAction >> intent [
	^ 'reads the failed step, its message and the stack the image copied into startup-status.json; the image is not changed'
]

{ #category : 'accessing' }
GtLReadStartupFailureAction >> label [
	^ 'Read the failed startup step'
]

{ #category : 'running' }
GtLReadStartupFailureAction >> performIn: aContext [
	aContext decided: (self workSessionIn: aContext) startupFailure printString
]
