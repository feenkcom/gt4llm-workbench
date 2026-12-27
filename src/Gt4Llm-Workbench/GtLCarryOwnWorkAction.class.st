"
I am the step of Refresh image and Update image that carries the work session's own work into the image that replaces its image.

I write the session's own Epicea changes since its first start (the code changes GT's Epicea records as the image is worked in), read from the old image's stores, into a changes file named by my operation (`carried-<operation id>.ombu`) and record it in `changes/sent.json`; every start of the new image replays it ({{gtClass:GtLCarriedWork}}). Changes an earlier carried file holds already are not carried again. I run before the swap, while the old image's stores still exist.

My undo ({{gtClass:GtLForgetCarriedWorkAction}}) forgets that file again: a failure or a cancel before the swap runs it, and so does an Undo of an operation cut before its swap. My check is satisfied when `changes/sent.json` records my file and the file is there. {{gtClass:GtLRefreshImagePlanner}} adds me.
"
Class {
	#name : 'GtLCarryOwnWorkAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLCarryOwnWorkAction class >> file: aBasename [
	^ self
		with: (Dictionary new
				at: 'file' put: aBasename;
				yourself)
]

{ #category : 'declaring' }
GtLCarryOwnWorkAction class >> jsonType [
	^ 'session.carryOwnWork'
]

{ #category : 'declaring' }
GtLCarryOwnWorkAction class >> parameters [
	^ {GtLParameter named: #file kind: #string}
]

{ #category : 'running' }
GtLCarryOwnWorkAction >> checkIn: aStep [
	"My file is named by my operation, so a record of it is my own carry, done once it is also there."

	| aDirectory aName |
	aDirectory := (self workSessionIn: aStep) directory.
	aName := self at: #file.
	((GtLSentChanges in: aDirectory) includes: aName)
		ifTrue: [ (aDirectory / 'changes' / aName) exists
				ifTrue: [ ^ GtLCheck
						satisfied: 'changes/sent.json records ' , aName , ' already, and the file is there' ].
			^ GtLCheck
				needed: 'changes/sent.json records ' , aName , ', but the file is not there' ].
	^ GtLCheck needed: 'changes/sent.json does not record ' , aName
]

{ #category : 'running' }
GtLCarryOwnWorkAction >> compensationIn: aStep [
	"Forgets my file and its record; whether the replay step goes is decided when the undo runs (GtLForgetCarriedWorkAction>>#removesReplayStepOf:)."

	^ GtLForgetCarriedWorkAction file: (self at: #file)
]

{ #category : 'accessing' }
GtLCarryOwnWorkAction >> intent [
	^ 'writes the session''s own changes since its first start (from the old image''s Epicea stores) to a changes file and records it in changes/sent.json: every start of the new image replays it; if the image is not swapped in, the file and its record are removed again'
]

{ #category : 'accessing' }
GtLCarryOwnWorkAction >> label [
	^ 'Carry the session''s own work'
]

{ #category : 'running' }
GtLCarryOwnWorkAction >> performIn: aStep [
	"Before the swap a failure, a cancel or an Undo forgets the carried file again (compensationIn:); after it, the file is the only copy of the session's work in the new image."

	(GtLCarriedWork
		workSession: (self workSessionIn: aStep)
		fileNamed: (self at: #file)) carry: aStep
]
