"
I am the journal of the invariant checker: a {{gtClass:GtLExampleFaultyJournal}} that tells {{gtClass:GtLInvariantChecker}} every line I write.

I tell the line, the image that wrote it and the lease under which the write policy allowed it, inside the checker's lock and together with the bytes ({{gtMethod:GtLInvariantCheckedJournal>>#write:}}). So the checker's record has the lines in the order they reached the file, and its lease log is an independent account of who held the lease at each write. The record is made in an ensure, so a writer terminated right after the bytes leaves no line the checker did not see. Once my image crashed ({{gtMethod:GtLInvariantCheckedJournal>>#beCrashed}}) I refuse every line, as the journal of an image that quit.
"
Class {
	#name : 'GtLInvariantCheckedJournal',
	#superclass : 'GtLExampleFaultyJournal',
	#instVars : [
		'checker',
		'writer',
		'allowedLease',
		'isCrashed',
		'name'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'writing' }
GtLInvariantCheckedJournal >> append: aDictionary beforeWrite: aBlock [
	isCrashed = true ifTrue: [ ^ GtLJournalUnavailable signal: 'the image quit' ].
	^ super append: aDictionary beforeWrite: aBlock
]

{ #category : 'failing' }
GtLInvariantCheckedJournal >> beCrashed [
	isCrashed := true
]

{ #category : 'initialization' }
GtLInvariantCheckedJournal >> checker: aChecker writer: aVmSession name: aName [
	checker := aChecker.
	writer := aVmSession.
	name := aName
]

{ #category : 'writing' }
GtLInvariantCheckedJournal >> fileEndsWith: theBytes [
	^ [ file exists and: [ (rotation bytesOfFile: file) endsWith: theBytes ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'writing' }
GtLInvariantCheckedJournal >> policyRefusal [
	"In my mutex: the lease the policy allowed this line under (the count of the checker's lease log)."

	| aCount aRefusal |
	aCount := checker leaseCount.
	aRefusal := super policyRefusal.
	allowedLease := aRefusal ifNil: [ aCount ] ifNotNil: [ nil ].
	^ aRefusal
]

{ #category : 'writing' }
GtLInvariantCheckedJournal >> write: theBytes [
	"The record is made in an ensure: a terminate of the writer right after the bytes must not leave a line in the file that the checker never saw."

	checker
		critical: [ | isWritten |
			isWritten := false.
			[ super write: theBytes.
			isWritten := true ]
				ensure: [ (isWritten or: [ self fileEndsWith: theBytes ])
						ifTrue: [ checker
								wrote: (GtLCanonicalJson read: theBytes utf8Decoded trimBoth)
								by: writer
								allowedUnder: allowedLease
								in: name ] ] ]
]
