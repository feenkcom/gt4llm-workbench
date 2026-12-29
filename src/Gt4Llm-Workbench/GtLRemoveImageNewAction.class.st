"
I am the undo of {{gtClass:GtLClearImageNewAction}}: I remove `image.new`, the new image of a Refresh or an Update that never took the old image's place.

Nothing but that operation uses `image.new`, so it can go, also for an operation cut before its swap and undone after a restart. So the steps that provision into `image.new`, such as the unpack of a release, need no undo of their own there. My check is satisfied when no `image.new` is left.
"
Class {
	#name : 'GtLRemoveImageNewAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRemoveImageNewAction class >> hostIntent [
	^ #refreshImage
]

{ #category : 'declaring' }
GtLRemoveImageNewAction class >> jsonType [
	^ 'session.removeImageNew'
]

{ #category : 'running' }
GtLRemoveImageNewAction >> checkIn: aContext [
	^ ((self workSessionIn: aContext) directory / 'image.new') exists
		ifTrue: [ GtLCheckResult needed: 'image.new is there' ]
		ifFalse: [ GtLCheckResult satisfied: 'no image.new is left' ]
]

{ #category : 'accessing' }
GtLRemoveImageNewAction >> intent [
	^ 'removes image.new, the new image that was never swapped in'
]

{ #category : 'accessing' }
GtLRemoveImageNewAction >> label [
	^ 'Remove image.new'
]

{ #category : 'running' }
GtLRemoveImageNewAction >> performIn: aContext [
	aContext host
		deleteTree: (self workSessionIn: aContext) directory / 'image.new'.
	aContext message: 'removed image.new'
]
