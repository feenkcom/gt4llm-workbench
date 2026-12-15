Extension { #name : 'GtLWorkSessionDescriptor' }

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionDescriptor >> unknownKeysFrom: aDescriptor [
	"The keys of the descriptor this work session read that it holds no value for: the unknown ones, the transfer, and the unknown keys of the last outcome."

	aDescriptor ifNil: [ ^ self ].
	unknownKeys := aDescriptor unknownKeys copy.
	transfer := aDescriptor transfer.
	(lastOutcome notNil and: [ aDescriptor lastOutcome notNil ])
		ifTrue: [ GtLPersistedKeys
				add: (GtLPersistedKeys unknownIn: aDescriptor lastOutcome besides: lastOutcome)
				to: lastOutcome ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionDescriptor >> writeOver: aDescriptorOnDisk backingUpTo: aFile [
	"Over the file as aDescriptorOnDisk read it (nil when there is none): never over one of a newer format, and one of an older format is copied to aFile first, once. I then know the format I was written in."

	| aJsonFile |
	aJsonFile := (self class jsonFileIn: directory)
			reading: (aDescriptorOnDisk ifNotNil: [ :aDescriptor | aDescriptor formatReading ]);
			backupFile: aFile;
			yourself.
	aJsonFile write: self asDictionary.
	formatReading := aJsonFile reading
]
