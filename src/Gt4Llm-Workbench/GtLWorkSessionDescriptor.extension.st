Extension { #name : 'GtLWorkSessionDescriptor' }

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionDescriptor >> unknownKeysFrom: aDescriptor [
	"The keys of the descriptor this work session read that it holds no value for: the unknown ones, and the unknown keys of the last outcome."

	aDescriptor ifNil: [ ^ self ].
	unknownKeys := aDescriptor unknownKeys copy.
	(lastOutcome notNil and: [ aDescriptor lastOutcome notNil ])
		ifTrue: [ GtLUnknownKeys
				add: (GtLUnknownKeys unknownIn: aDescriptor lastOutcome besides: lastOutcome)
				to: lastOutcome ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionDescriptor >> writeOver: aDescriptorOnDisk [
	"Over the file as aDescriptorOnDisk read it (nil when there is none), never over one of a newer format. I then know the format I was written in."

	| aJsonFile |
	aJsonFile := (self class jsonFileIn: directory)
			reading: (aDescriptorOnDisk ifNotNil: [ :aDescriptor | aDescriptor formatReading ]);
			yourself.
	aJsonFile write: self asDictionary.
	formatReading := aJsonFile reading
]
