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
GtLRemoveImageNewAction >> checkIn: aStep [
	^ ((self workSessionIn: aStep) directory / 'image.new') exists
		ifTrue: [ GtLCheck needed: 'image.new is there' ]
		ifFalse: [ GtLCheck satisfied: 'no image.new is left' ]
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
GtLRemoveImageNewAction >> performIn: aStep [
	aStep host deleteTree: (self workSessionIn: aStep) directory / 'image.new'.
	aStep message: 'removed image.new'
]
