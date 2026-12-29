"
I am the guard of Start MCP server: I refuse while the running image runs workbench code that reads an older `session.json` format than this workbench image writes.

Such an image could not read the new service from its descriptor until it restarts. My check says impossible then, so the plan fails before anything changes; I change nothing. {{gtClass:GtLStartMcpServerPlanner}} adds me.
"
Class {
	#name : 'GtLCheckImageCodeAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLCheckImageCodeAction class >> jsonType [
	^ 'image.checkCode'
]

{ #category : 'accessing' }
GtLCheckImageCodeAction class >> olderCodeText [
	^ 'the image runs older workbench code, which cannot read the service from session.json: restart it first'
]

{ #category : 'running' }
GtLCheckImageCodeAction >> checkIn: aContext [
	(self workSessionIn: aContext) runsOlderWorkbenchCode
		ifTrue: [ ^ GtLCheckResult impossible: self class olderCodeText ].
	^ GtLCheckResult needed: 'the image reads this descriptor'
]

{ #category : 'accessing' }
GtLCheckImageCodeAction >> intent [
	^ 'checks that the running image can read the descriptor this workbench image writes'
]

{ #category : 'accessing' }
GtLCheckImageCodeAction >> label [
	^ 'Check the image''s code'
]

{ #category : 'running' }
GtLCheckImageCodeAction >> performIn: aContext [
	(self workSessionIn: aContext) runsOlderWorkbenchCode
		ifTrue: [ ^ self error: self class olderCodeText ].
	aContext message: 'the image reads this descriptor'
]
