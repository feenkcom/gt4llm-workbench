"
I test the journal of a target ({{gtClass:GtLJournal}}): the required record of what its operations did, one JSON line per event.

They cover:
- it is required: an operation is admitted only when its started line is written, and the journal never creates its folder ({{gtMethod:GtLOperationJournalExamples>>#aTargetsJournalIsRequiredAndNeverRecreatesItsFolder}})
- an operation that creates its target journals in the parent's journal first ({{gtMethod:GtLOperationJournalExamples>>#aCreateJournalsInTheParentJournalBeforeTheTargetsFolderExists}})
- its reader is tolerant: a torn, orphan, repeated or odd line, or one of a newer format, is a problem of the reader, and the journal stays writable ({{gtMethod:GtLOperationJournalExamples>>#theJournalReadsTornOrphanAndDuplicateLines}})
- a journal that cannot be read refuses operations until it reads
- writes on a disk: several writers append to one file without losing a line, an append survives another image moving the file away, and a failed append leaves no file open
- its rotation: it keeps the lines of every open operation ({{gtMethod:GtLOperationJournalExamples>>#aRotationKeepsTheEpochAndTheLinesOfWhatDidNotEnd}}), and a plan of an earlier lease tenure is stale whatever epoch the journals still tell, after a restart ({{gtMethod:GtLOperationJournalExamples>>#aPlanOfAnEarlierVmSessionIsStale}}) and after another image held the lease ({{gtMethod:GtLOperationJournalExamples>>#aPlanShownBeforeAnotherImageRanIsStaleAfterARotation}})
- a rotation cut at any point, or racing a rotation of another image, loses no open line
- a restore reads the journal back, and an older read is discarded

{{gtExample:GtLOperationJournalExamples>>#aLineOfValuesOfAnotherTypeIsAProblemAndTheJournalStaysWritable|codeExpanded=false|previewExpanded=true|previewShow=#gtProblemsFor:|previewHeight=250}}

{{gtExample:GtLOperationJournalExamples>>#aLineOfANewerFormatIsLeftOutAsAProblem|codeExpanded=false|previewExpanded=true|previewShow=#gtProblemsFor:|previewHeight=200}}
"
Class {
	#name : 'GtLOperationJournalExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Journal',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Journal'
}

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aCreateJournalsInTheParentJournalBeforeTheTargetsFolderExists [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a create journals in the parent journal before the targets folder exists'>
	| anEnvironment aWorkbench aTarget aPlan anOperation |
	anEnvironment := self environment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	aTarget := GtLOperationTarget
			id: 'workSession:new-1'
			environment: anEnvironment
			journal: (GtLJournal file: (anEnvironment host fileAt: (GtLLocation root: 'sessions' path: 'new-1/logs/operations.jsonl')))
			factSource: GtLBlockFactSource new.
	aTarget parentJournal: aWorkbench journal.
	aPlan := self
			planOn: aTarget
			with: {GtLBlockAction label: 'Create the folder' do: [ :aStep | aStep host ensureFolder: (GtLLocation root: 'sessions' path: 'new-1') ]}.
	aPlan journalsInParent: true.
	self assert: ((GtLPlan fromRecord: aPlan asRecord) journalsInParent).
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	self deny: aTarget journal file exists.
	self assert: (aWorkbench journal operationAt: anOperation id) isDone.
	self assert: (aTarget operations collect: [ :each | each id ]) asArray equals: {anOperation id}.
	^ anOperation
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aFirstRotationCutWhileWritingItsGenerationLeavesNoProblem [
	"A first rotation was cut while it wrote its new generation: there is no generation yet, the set-aside file holds every line, and journal.1.jsonl.new ends in a torn line. A reader reads the new generation in place of the missing one without its torn tail, so it reads every line once and has no problem."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation keeps the lines of what did not end'>
	| aFolder aJournal theLines aTime theRead |
	aFolder := FileSystem memory / 'root'.
	aFolder ensureCreateDirectory.
	aJournal := GtLJournal file: aFolder / 'journal.jsonl'.
	aJournal otherEvents: #(#observation).
	aTime := DateAndTime
			year: 2026
			month: 12
			day: 20
			hour: 10
			minute: 0
			second: 0.
	theLines := (1 to: 3)
			collect: [ :each | 
				GtLCanonicalJson
					lineOf: (GtLJournal
							otherLine: #observation
							time: aTime + each minutes
							data: (OrderedDictionary new
									at: 'from' put: 'stopped';
									at: 'to' put: each printString;
									yourself)) ].
	aJournal rotation rotatingFile
		writeStreamDo: [ :aStream | 
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aJournal rotation newRotatedFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: theLines first;
				lf;
				nextPutAll: (theLines second first: 20) ].
	self assert: aJournal rotation rotatedFile exists not.
	theRead := aJournal read.
	self assert: theRead problems isEmpty.
	self
		assert: (theRead otherLines select: [ :each | (each at: 'event') = 'observation' ]) size
		equals: 3.
	^ theRead
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aJournalFileAnotherImageCreatedMeanwhileKeepsItsLine [
	"The first line of a journal finds its file missing, and another image creates the file and appends its line before this one creates it (here another journal object appends right after the check). The file is created exclusively (DiskStore>>#gtlCreateEmptyFileExclusively:, a temporary file linked to its name), so the other image's file is left as it is and this line goes after its line; a file opened for writing (the VM tries 'r+b', then 'w+b') emptied a file another image created in between. The folder of a journal is never made: in a missing one the line is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a missing journal file is created without emptying the file another image created meanwhile'>
	| aDirectory aFile isCreated theEvents theNames aMissing aRefusal |
	aDirectory := (FileLocator temp / ('gtl-journal-create-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	aFile := aDirectory / 'journal.jsonl'.
	aMissing := aDirectory / 'deleted' / 'journal.jsonl'.
	[ self deny: aFile exists.
	(GtLJournal file: aFile)
		appendOther: 'leaseTaken'
		time: DateAndTime now
		data: Dictionary new.
	isCreated := aFile fileSystem store gtlCreateEmptyFileExclusively: aFile.
	(GtLJournal file: aFile)
		appendOther: 'leaseNoted'
		time: DateAndTime now
		data: Dictionary new.
	theEvents := aFile contents lines
			collect: [ :each | (GtLCanonicalJson read: each) at: 'event' ].
	aRefusal := [ aMissing fileSystem store gtlAppend: #[10] to: aMissing.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	theNames := aDirectory children collect: [ :each | each basename ] ]
		ensure: [ aDirectory ensureDeleteAll ].
	self deny: isCreated.
	self assert: theEvents asArray equals: #('leaseTaken' 'leaseNoted').
	self assert: aRefusal notNil.
	self assert: theNames asArray equals: #('journal.jsonl').
	^ theEvents
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aJournalRotatesAndIsReadAcrossBothFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal rotates and is read across both files'>
	| anEnvironment aTarget aFirst aSecond theOperations |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFirst := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aTarget journal rotation rotateBytes: aTarget journal file size + 1.
	aSecond := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: aTarget journal rotation rotatedFile exists.
	self
		assert: (aTarget journal rotation rotatedFile contents includesSubstring: aSecond id).
	self assert: (aTarget journal file contents includesSubstring: aSecond id).
	theOperations := aTarget journal operations.
	self
		assert: (theOperations collect: [ :each | each id ]) asArray
		equals: {aFirst id.
				aSecond id}.
	self assert: (theOperations allSatisfy: [ :each | each isDone ]).
	self assert: aTarget journal readProblems isEmpty.
	^ theOperations
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aJournalThatCannotBeReadRefusesUntilItReads [
	"A journal that cannot be read refuses plans and submits with a text, is read again at the next use, and its reader never signals."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal that cannot be read refuses until it reads'>
	| aFirst aJournalFile aSecond aRestarted aPlan aRefused anOperation |
	aFirst := self environment.
	aJournalFile := (self installation: 'gt-1' in: aFirst) journal file.
	aJournalFile ensureCreateDirectory.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aSecond register: GtLExamplePlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aPlan := self planOn: aRestarted with: {GtLExampleSatisfiedAction new}.
	aRefused := aSecond runner submit: (GtLPlan fromRecord: aPlan asRecord).
	self assert: aRefused isRefused.
	self
		assert: (aRefused reason
				beginsWith: 'the journal of ' , aRestarted id , ' cannot be read: ').
	self
		assert: (GtLExamplePlanner new planFor: nil on: aRestarted) refusal
		equals: aRefused reason.
	self assert: aRestarted journal operations isEmpty.
	self assert: aRestarted journal unreadableFiles size equals: 1.
	aJournalFile ensureDeleteAll.
	anOperation := aSecond runner submit: (GtLPlan fromRecord: aPlan asRecord).
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aJournalThatCannotBeWrittenLaterIsFlagged [
	"A line after the started one that cannot be written is flagged (isJournalComplete), and the run goes on, except before a perform: a step whose undo line cannot be journaled fails without performing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal that cannot be written later is flagged'>
	| anEnvironment aTarget aPlan anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self
			planOn: aTarget
			with: {GtLBlockAction
						label: 'Delete the target'
						do: [ :aStep | aTarget journal targetDeleted ].
					GtLExampleWriteJsonAction
						file: (GtLLocation root: 'images' path: 'gt-1.json')
						contents: Dictionary new}.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: 'its undo could not be journaled: its target was deleted: the journal is never written again').
	self
		deny: (anEnvironment host exists: (GtLLocation root: 'images' path: 'gt-1.json')).
	self deny: anOperation isJournalComplete.
	self
		assert: anOperation journalProblems first
		equals: 'stepEnded: its target was deleted: the journal is never written again'.
	self assert: (GtLJournal file: aTarget journal file) readProblems isEmpty.
	self
		assert: ((GtLJournal file: aTarget journal file) operationAt: anOperation id) state
		equals: #interrupted.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aJournalWhoseFileIsAFolderOnDiskCannotBeRead [
	"On a real disk a read stream on a folder never reaches its end, so a folder at the path of a journal file is refused before it is read: the read notes the file as unreadable with that reason (a restore refuses until it reads), and an append is refused, in a moment instead of never."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal that cannot be read refuses until it reads'>
	| aDirectory aJournal aReading anAppend |
	aDirectory := (FileLocator temp / ('gtl-journal-folder-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ (aDirectory / 'journal.jsonl') ensureCreateDirectory.
	aJournal := GtLJournal file: aDirectory / 'journal.jsonl'.
	aReading := self within: 10 seconds value: [ aJournal read ].
	self
		assert: aReading unreadableFiles asArray
		equals: #('journal.jsonl cannot be read: it is a folder, not a file').
	anAppend := self
			within: 10 seconds
			value: [ [ aJournal
					append: (Dictionary new
							at: 'event' put: 'example';
							yourself).
				nil ]
					on: GtLJournalUnavailable
					do: [ :anError | anError return: anError messageText ] ].
	self
		assert: anAppend
		equals: 'the file system refused: it is a folder, not a file' ]
		ensure: [ aDirectory ensureDeleteAll ].
	^ aReading
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aJournalWithATornUtf8TailAndLinesOfOtherShapesStaysWritable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal with a torn UTF-8 tail and lines of other shapes stays writable'>
	| anEnvironment aTarget aFirst aSecond theOperations aJournal |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFirst := anEnvironment runner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aTarget journal file
		binaryWriteStreamDo: [ :s |
			s setToEnd.
			s nextPutAll: '{"operation":null,"seq":1,"event":"leaseTaken","time":"t","holder":"wb"}' utf8Encoded; nextPut: 10.
			s nextPutAll: '[1,2]' utf8Encoded; nextPut: 10.
			s nextPutAll: '{"operation":"launcher-vm1-77","seq":"one"}' utf8Encoded; nextPut: 10.
			s nextPutAll: '{"operation":"launcher-vm1-78","seq":1,"event":"stepStretched","time":"t"}' utf8Encoded; nextPut: 10.
			s nextPutAll: '{"operation":"launcher-vm1-9","seq":1,"note":"caf' utf8Encoded; nextPut: 16rC3 ].
	aSecond := anEnvironment runner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: aSecond isDone.
	aJournal := GtLJournal file: aTarget journal file.
	theOperations := aJournal operations.
	self assert: (theOperations collect: [ :each | each id ]) asArray equals: {aFirst id. aSecond id}.
	self assert: (theOperations allSatisfy: [ :each | each isDone ]).
	self assert: (aJournal otherLines collect: [ :each | each at: 'event' ]) asArray equals: #('leaseTaken').
	self
		assert: aJournal readProblems asArray
		equals: {'line ' , (aFirst events size + 2) printString , ' is not a JSON object'.
				'line ' , (aFirst events size + 5) printString , ' is not valid UTF-8 (a torn line?)'.
				'a line of ''launcher-vm1-77'' is not an event'.
				'an unknown event ''stepStretched'' of ''launcher-vm1-78'''}.
	^ aJournal
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aLineAppendedWhileAnotherWriterRotatesIsKept [
	"Two journal objects on one file on disk, as an image that froze inside an append and the image that holds the lease now. The first has opened the current file to append its line when the second rotates: the rotation sets that file aside, carries it into the next generation and removes it, and only then the first writes. Its write went to the removed file, so it appends the line again to the file now at the path (GtLAtomicFile>>#append:): every line is read back, once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two journal objects that append to one file at once lose no line and write none inside another'>
	| aDirectory aStore aFirst aSecond aLineOf theLines |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aDirectory := (FileLocator temp
			/ ('gtl-journal-rotation-' , UUID new asString36)) asFileReference
			ensureCreateDirectory.
	aLineOf := [ :aJournal :aWriter :anIndex | 
		aJournal
			appendOther: 'appended'
			time: DateAndTime now
			data: (OrderedDictionary new
					at: 'writer' put: aWriter;
					at: 'line' put: anIndex;
					yourself) ].
	[ aStore := GtLExampleInterruptedDiskStore new.
	aFirst := GtLJournal
			file: ((FileSystem store: aStore) referenceTo: (aDirectory / 'gt-1.jsonl') path).
	aSecond := GtLJournal file: aDirectory / 'gt-1.jsonl'.
	aSecond rotation rotateBytes: 1.
	aLineOf
		value: aSecond
		value: 'second'
		value: 1.
	aStore
		whenAppendOpened: [ aLineOf
				value: aSecond
				value: 'second'
				value: 2 ].
	aLineOf
		value: aFirst
		value: 'first'
		value: 1.
	theLines := (GtLJournal file: aDirectory / 'gt-1.jsonl') lines
			collect: [ :each | 
				(each value at: 'data')
					in: [ :aData | (aData at: 'writer') -> (aData at: 'line') ] ] ]
		ensure: [ aDirectory ensureDeleteAll ].
	self
		assert: theLines asArray
		equals: {'second' -> 1.
				'second' -> 2.
				'first' -> 1}.
	^ theLines
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aLineOfANewerFormatIsLeftOutAsAProblem [
	"A line carries a top-level version only above version 1 of the journal's line format. A reader of version 1 leaves out a line of a newer version as a problem, an operation's line or one of no operation alike, and reads the others; a version that is not an integer is left out as a problem of its own. The declared line format reads the same key."

	<gtExample>
	<return: #GtLJournalReading>
	<gtLRequirement: 'agent-workbench/request-17.3 a line of another shape is a problem of the reader'>
	| aTarget aDone aTime aReading |
	aTarget := self installation.
	aDone := aTarget environment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aTime := DateAndTime now printString.
	aTarget journal file
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			{'{"data":{"holderId":"vm-9"},"event":"leaseTaken","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '","version":2}'.
				'{"data":{"plan":{}},"event":"started","operation":"newer-1","seq":1,"step":null,"time":"'
					, aTime , '","version":2}'.
				'{"data":{"plan":{}},"event":"started","operation":"float-1","seq":1,"step":null,"time":"'
					, aTime , '","version":1.0}'}
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	aReading := (GtLJournal file: aTarget journal file) read.
	self
		assert: (aReading operations collect: [ :each | each id ]) asArray
		equals: {aDone id}.
	self assert: aReading otherLines isEmpty.
	self
		assert: aReading problems asArray
		equals: #('a line of a newer format (version 2) is left out' 'a line of a newer format (version 2) is left out' 'a line whose version is not an integer (1.0) is left out').
	self assert: GtLJournal lineFormat version equals: 1.
	self
		assert: (GtLJournal lineFormat
				read: (GtLCanonicalJson read: '{"event":"started","operation":"newer-1","version":2}'))
				problems
		equals: #('journal.jsonl (one line) format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only').
	^ aReading
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aLineOfAnotherShapeIsAProblemOfTheReader [
	"A started line whose plan cannot be read is a problem of the reader; that operation holds no undo, and the target still plans and runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a line of another shape is a problem of the reader'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aTarget journal
		append: (OrderedDictionary new
				at: 'operation' put: 'newer-vm9-1';
				at: 'seq' put: 1;
				at: 'event' put: 'started';
				at: 'time' put: DateAndTime now printString;
				at: 'step' put: nil;
				at: 'data' put: (Dictionary new at: 'plan' put: 'a plan of another shape'; yourself);
				yourself).
	self assert: (aTarget journal operations collect: [ :each | each id ]) asArray equals: #('newer-vm9-1').
	self assert: (aTarget journal readProblems anySatisfy: [ :each | each beginsWith: 'the plan of newer-vm9-1 cannot be read' ]).
	self assert: aTarget ensureRestored isNil.
	anOperation := anEnvironment runner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aLineOfValuesOfAnotherTypeIsAProblemAndTheJournalStaysWritable [
	"JSON lines whose values have another type (a time that does not parse, an operation that is a number or a list, data that is a number or null, an ended state that is a number, a step state that is a number, of the operation or of an Undo of another one) are problems of the reader, never errors; an Undo left out so is not a repair, and the operation it would repair reads its pending undo and plans its Undo as before. The operations around them read back as before, and two rotations after them still write, keep the pending undo, and keep the lines of the operation that could not be read back."

	<gtExample>
	<return: #GtLJournal>
	<gtLRequirement: 'agent-workbench/request-17.3 a line of another shape is a problem of the reader'>
	| aTarget aRunner aDone anOpen thePending aTime aReading theAfter aStarted aBadStep aBadUndo |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	aDone := aRunner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	anOpen := self failedChangeOf: #('b') on: aTarget.
	thePending := self labelsOf: anOpen pendingUndo actions.
	self assert: thePending notEmpty.
	aTime := DateAndTime now printString.
	aStarted := aTarget journal lines
			detect: [ :each | 
				(each at: 'operation' ifAbsent: [ nil ]) = anOpen id
					and: [ (each at: 'event') = 'started' ] ].
	aBadStep := GtLCanonicalJson read: (GtLCanonicalJson lineOf: aStarted).
	aBadStep at: 'operation' put: 'bad-step'.
	aBadUndo := GtLCanonicalJson read: (GtLCanonicalJson lineOf: aStarted).
	aBadUndo at: 'operation' put: 'bad-undo'.
	(aBadUndo at: 'data') at: 'plan' put: (anOpen planUndoOn: aTarget) asRecord.
	aTarget journal file
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			{'{"data":{},"event":"started","operation":"bad-time","seq":1,"step":null,"time":"t"}'.
				'{"data":{},"event":"started","operation":5,"seq":1,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":{},"event":"started","operation":["a"],"seq":1,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":5,"event":"started","operation":"bad-data","seq":1,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":{"state":5},"event":"ended","operation":"bad-state","seq":1,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":null,"event":"ended","operation":"bad-null","seq":1,"step":null,"time":"'
					, aTime , '"}'.
				GtLCanonicalJson lineOf: aBadStep.
				'{"data":{"state":5},"event":"stepEnded","operation":"bad-step","seq":2,"step":1,"time":"'
					, aTime , '"}'.
				GtLCanonicalJson lineOf: aBadUndo.
				'{"data":{"state":5},"event":"stepEnded","operation":"bad-undo","seq":2,"step":1,"time":"'
					, aTime , '"}'}
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	aReading := (GtLJournal file: aTarget journal file) read.
	self
		assert: ((aReading operations collect: [ :each | each id ])
				includesAll: {aDone id.
						anOpen id}).
	self
		assert: (self
				labelsOf: (aReading operations detect: [ :each | each id = anOpen id ]) pendingUndo
						actions)
		equals: thePending.
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'a line of ''bad-time'' is not an event' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'a line of 5 is not an event' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'a line of #(''a'') is not an event' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'a line of ''bad-data'' is not an event' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'the operation bad-state cannot be read back' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'a line of ''bad-null'' is not an event' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'the operation bad-step cannot be read back' ]).
	self
		assert: (aReading problems
				anySatisfy: [ :each | each beginsWith: 'the operation bad-undo cannot be read back' ]).
	self
		assert: (self labelsOf: (aTarget journal operationAt: anOpen id) pendingUndo actions)
		equals: thePending.
	self
		assert: ((aTarget journal operationAt: anOpen id) planUndoOn: aTarget) steps notEmpty.
	aTarget journal rotation rotateBytes: 1.
	theAfter := (1 to: 2)
			collect: [ :each | aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self assert: (theAfter allSatisfy: [ :each | each isDone ]).
	self assert: aTarget journal rotation rotatedFile exists.
	self
		assert: (self labelsOf: (aTarget journal operationAt: anOpen id) pendingUndo actions)
		equals: thePending.
	self
		assert: (aTarget journal readProblems
				anySatisfy: [ :each | each beginsWith: 'the operation bad-state cannot be read back' ]).
	self assert: aTarget journal writeProblems isEmpty.
	^ aTarget journal
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aPlanOfAnEarlierVmSessionIsStale [
	"A plan shown before the image restarted is stale, whatever epoch the journals still tell. A rotation may drop the lines with a target's highest epoch: here the kept lines are refusals, which carry none, so the restarted target counts a lower epoch than the plan's; the plan is refused all the same."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before the image restarted is stale'>
	| anEnvironment aTarget aShown aSecond aRestarted aRefused |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	3
		timesRepeat: [ self
				assert: (anEnvironment runner submit: (self plan: Dictionary new on: aTarget)) state
				equals: #done ].
	aShown := self plan: Dictionary new on: aTarget.
	self assert: aShown epoch equals: 6.
	aTarget journal rotation rotateBytes: 1500.
	30
		timesRepeat: [ | aPlan |
			aPlan := self plan: {'settings' -> #(#('s' 'v0' 'v1'))} on: aTarget.
			aPlan steps first beLosingWork: 'the old value of s'.
			self assert: (anEnvironment runner submit: aPlan) isRefused ].
	self
		assert: ((GtLJournal file: aTarget journal file) operations
				allSatisfy: [ :each | each isRefused ]).
	aSecond := self secondLeaseHolderOn: anEnvironment.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aRestarted ensureRestored.
	self assert: aRestarted epoch < aShown epoch.
	aRefused := aSecond runner submit: (GtLPlan fromRecord: aShown asRecord).
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	self
		assert: (aSecond runner submit: (self plan: Dictionary new on: aRestarted)) isDone.
	^ aRefused
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aPlanShownBeforeAnotherImageRanIsStaleAfterARotation [
	"vm1 shows a plan, vm2 takes the lease and runs an operation on the same target, and refused submits rotate vm2's lines away, so the journal holds only refusals and the target's epoch does not tell that vm2 ran. vm1 takes the lease again: the plan is refused by its lease tenure all the same."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again, also when a rotation dropped the lines of what the other image ran'>
	| anEnvironment aTarget aShown aSecond aTargetOfTheSecond anOther aRefused |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	3
		timesRepeat: [ self
				assert: (anEnvironment runner submit: (self plan: Dictionary new on: aTarget)) isDone ].
	aShown := self plan: Dictionary new on: aTarget.
	self assert: aShown epoch equals: 6.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	anEnvironment noteLeaseHolder: 'vm2'.
	aTargetOfTheSecond := self installation: 'gt-1' in: aSecond.
	anOther := aSecond runner
			submit: (self plan: Dictionary new on: aTargetOfTheSecond).
	self assert: anOther isDone.
	aTargetOfTheSecond journal rotation rotateBytes: 1500.
	30
		timesRepeat: [ | aPlan |
			aPlan := self
					plan: {'settings' -> #(#('s' 'v0' 'v1'))}
					on: aTargetOfTheSecond.
			aPlan steps first beLosingWork: 'the old value of s'.
			self assert: (aSecond runner submit: aPlan) isRefused ].
	self
		assert: ((GtLJournal file: aTargetOfTheSecond journal file) operations
				allSatisfy: [ :each | each isRefused ]).
	aSecond noteLeaseHolder: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	aRefused := anEnvironment runner submit: aShown.
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	^ aRefused
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aRefusedThenAdmittedIdSurvivesTwoRotations [
	"A plan refused once (no confirmation) and admitted under the same id: its started line starts a new attempt, so two rotations keep its group while it waits, and a reader finds it before and after its end."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a refused then admitted id survives two rotations'>
	| anEnvironment aTarget aGate aPlan aRefused anOperation aBefore anAfter aReader |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	aPlan := self
			plan: {'settings' -> #(#('s' 'v0' 'v1')).
					'gateAfter' -> aGate}
			on: aTarget.
	aPlan steps first beLosingWork: 'the old value of s'.
	aRefused := anEnvironment runner submit: aPlan.
	self assert: aRefused isRefused.
	anOperation := anEnvironment runner
			submit: aPlan
			confirmed: aPlan digest
			requester: 'example'
			cause: nil
			parent: nil.
	self
		waitUntil: [ anOperation stepRuns size >= 2
				and: [ (anOperation stepRuns at: 2) state = #running ] ].
	aTarget journal rotation rotateBytes: 2500.
	60
		timesRepeat: [ anEnvironment runner submit: (self plan: Dictionary new on: aTarget) ].
	self assert: aTarget journal rotation rotatedFile exists.
	aReader := GtLJournal file: aTarget journal file.
	aBefore := aReader operationAt: anOperation id.
	self assert: aBefore notNil.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	aReader := GtLJournal file: aTarget journal file.
	anAfter := aReader operationAt: anOperation id.
	self assert: anAfter state equals: #done.
	self
		assert: (aReader readProblems select: [ :each | each includesSubstring: anOperation id ])
				isEmpty.
	^ anAfter
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationAfterOneCutBeforeItsRenameKeepsTheOpenLines [
	"Run h, seed 6021: a rotation was cut (a terminate) after it removed the old generation and before it renamed the new one. A reader reads the new one in its place, and so does the next rotation: the lines of an operation with a pending undo are carried, not dropped with the new generation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation after one cut before its rename keeps the open lines'>
	| aTarget aRunner anOpen aJournal aNew aReader |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOpen := self failedChangeOf: #('b') on: aTarget.
	aJournal := aTarget journal.
	aJournal rotation rotateBytes: 1500.
	10
		timesRepeat: [ aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self assert: aJournal rotation rotatedFile exists.
	aNew := aJournal rotation newRotatedFile.
	aJournal rotation rotatedFile copyTo: aNew.
	aJournal rotation rotatedFile delete.
	20
		timesRepeat: [ aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self assert: aJournal rotation rotatedFile exists.
	self deny: aNew exists.
	aReader := GtLJournal file: aJournal file.
	self
		assert: ((aReader operationAt: anOpen id)
				ifNotNil: [ :anOperation | self labelsOf: anOperation pendingUndo actions ])
		equals: #('Restore b').
	^ aReader
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aRotationCutBeforeItsRenameLosesNoLine [
	"A rotation writes the new generation aside, removes the old one, renames the new one and removes the current file; cut after the removal, only the new generation and the current file are left, and the reader reads the new generation in place of the old."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation cut before its rename loses no line'>
	| aTarget aRunner anOpen aJournal aNew |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOpen := self failedChangeOf: #('b') on: aTarget.
	aJournal := aTarget journal.
	aJournal rotation rotateBytes: 1500.
	10
		timesRepeat: [ aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self assert: aJournal rotation rotatedFile exists.
	aNew := aJournal rotation rotatedFile parent
			/ (aJournal rotation rotatedFile basename , '.new').
	aJournal rotation rotatedFile copyTo: aNew.
	aJournal rotation rotatedFile delete.
	self
		assert: ((aJournal operationAt: anOpen id)
				ifNotNil: [ :anOperation | self labelsOf: anOperation pendingUndo actions ])
		equals: #('Restore b').
	^ aJournal
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aRotationKeepsARunningRepairAndItsOperation [
	"The operation failed and undid everything, so it has nothing pending; its Plan again runs while the journal rotates. A group (an operation and its repairs) is dropped only when every member ended, so both stay, and the Plan again reads back done with its started line."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation keeps a running repair and its operation'>
	| anEnvironment aTarget aRunner aFailing aHeld anOperation aPlan aPlanAgain theIds |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aRunner := anEnvironment runner.
	aFailing := self gate.
	aHeld := self gate.
	anOperation := aRunner
			submit: (self
					plan: {'settings' -> #(#('s' 'v0' 'v1')).
							'failUntilOpen' -> aFailing}
					on: aTarget).
	anOperation waitWithin: 3 seconds.
	self assert: anOperation pendingUndo actions isEmpty.
	GtLExampleGateAction open: aFailing.
	aPlan := (anOperation planAgainOn: aTarget)
			add: (GtLExampleGateAction gate: aHeld);
			yourself.
	aPlanAgain := aRunner submit: aPlan.
	self waitUntil: [ aPlanAgain stepRuns last state = #running ].
	aTarget journal rotation rotateBytes: 3000.
	40 timesRepeat: [ aRunner submit: (self plan: Dictionary new on: aTarget) ].
	self assert: aTarget journal rotation rotatedFile exists.
	theIds := (aTarget journal operations collect: [ :each | each id ]) asSet.
	self assert: (theIds includes: anOperation id).
	self assert: (theIds includes: aPlanAgain id).
	GtLExampleGateAction open: aHeld.
	aPlanAgain waitWithin: 3 seconds.
	self assert: aPlanAgain isDone.
	self assert: (aTarget journal operationAt: aPlanAgain id) state equals: #done.
	self
		assert: (aTarget journal readProblems
				noneSatisfy: [ :each | each includesSubstring: aPlanAgain id ]).
	^ aPlanAgain
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aRotationKeepsOnlyOpenOperations [
	"A rotation drops refused operations, done ones, and an operation whose repair ended done with that repair; it keeps an operation whose undo is still pending, with its failed Undo, so its pending undo is the same after the rotation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation keeps only open operations'>
	| aTarget aRunner theRefused anAccepted anOpen aFailedUndo thePending theIds |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	theRefused := (1 to: 3)
			collect: [ :each | 
				aRunner
					submit: ((self planOn: aTarget with: {GtLExampleSatisfiedAction new})
							refusal: 'refused for the example';
							yourself) ].
	anAccepted := self failedChangeOf: #('a') on: aTarget.
	self assert: (aRunner submit: (anAccepted planAcceptAsIsOn: aTarget)) isDone.
	anOpen := self failedChangeOf: #('b' 'c') on: aTarget.
	aTarget environment host deleteTree: (self blocker: 'b').
	aFailedUndo := aRunner submit: (anOpen planUndoOn: aTarget).
	self assert: aFailedUndo state equals: #failed.
	thePending := self labelsOf: anOpen pendingUndo actions.
	self assert: thePending equals: #('Restore c').
	aTarget journal rotation rotateBytes: 3000.
	40
		timesRepeat: [ aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self assert: aTarget journal rotation rotatedFile exists.
	theIds := (aTarget journal operations collect: [ :each | each id ]) asSet.
	self assert: (theRefused noneSatisfy: [ :each | theIds includes: each id ]).
	self deny: (theIds includes: anAccepted id).
	self assert: (theIds includes: anOpen id).
	self assert: (theIds includes: aFailedUndo id).
	self
		assert: (self labelsOf: (aTarget journal operationAt: anOpen id) pendingUndo actions)
		equals: thePending.
	^ theIds
]

{ #category : 'examples' }
GtLOperationJournalExamples >> aRotationKeepsTheEpochAndTheLinesOfWhatDidNotEnd [
	"In the root journal, a Create that runs across several rotations keeps its lines (its started line, its plan, its undo), and the next VM session restores the epoch of a target whose oldest operations were dropped with the oldest generation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation keeps the epoch and the lines of what did not end'>
	| aFirst aWorkbench aLongTarget aShortTarget aGate aLong theShort aSecond aRestartedWorkbench aRestarted aReadBack |
	aFirst := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aWorkbench := self workbenchTargetIn: aFirst.
	aWorkbench journal rotation rotateBytes: 3000.
	aLongTarget := self
			session: 'long-1'
			in: aFirst
			parent: aWorkbench.
	aShortTarget := self
			session: 'short-1'
			in: aFirst
			parent: aWorkbench.
	aGate := 'n8-' , (UUID new asString first: 8).
	aLong := aFirst runner
			submit: ((self planOn: aLongTarget with: {GtLExampleGateAction gate: aGate})
					journalsInParent: true;
					yourself).
	self waitUntil: [ aLong stepRuns first state = #running ].
	theShort := (1 to: 12)
			collect: [ :each | 
				| anOperation |
				anOperation := aFirst runner
						submit: ((self planOn: aShortTarget with: {GtLExampleSatisfiedAction new})
								journalsInParent: true;
								yourself).
				anOperation waitWithin: 3 seconds.
				anOperation ].
	self assert: (theShort allSatisfy: [ :each | each isDone ]).
	self
		deny: (aWorkbench journal operations
				anySatisfy: [ :each | each id = theShort first id ]).
	GtLExampleGateAction open: aGate.
	aLong waitWithin: 3 seconds.
	self assert: aLong isDone.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aRestartedWorkbench := self workbenchTargetIn: aSecond.
	aReadBack := (self
			session: 'long-1'
			in: aSecond
			parent: aRestartedWorkbench) operations
			detect: [ :each | each id = aLong id ].
	self assert: aReadBack plan notNil.
	self assert: aReadBack isDone.
	self
		deny: (aRestartedWorkbench journal readProblems
				anySatisfy: [ :each | each includesSubstring: aLong id ]).
	aRestarted := self
			session: 'short-1'
			in: aSecond
			parent: aRestartedWorkbench.
	self assert: aRestarted epoch equals: aShortTarget epoch.
	self assert: aRestarted epoch equals: 24.
	^ aReadBack
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationLockFromTheFutureBlocksRotationOnlyUpToTheStaleAge [
	"A rotation lock whose time is ahead of this image's clock (a clock set back, a folder shared between machines) is kept while it is ahead by less than rotationLockStaleAge, as a fresh lock is; further ahead it is stale, so it never blocks rotation until the clock catches up."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation lock from the future is stale once it is further ahead than the stale age'>
	| aJournal aLock |
	aJournal := GtLJournal file: FileSystem memory root / 'journals' / 'gt-1.jsonl'.
	aJournal file parent ensureCreateDirectory.
	aJournal
		appendOther: 'leaseTaken'
		time: DateAndTime now
		data: Dictionary new.
	aJournal rotation rotateBytes: 1.
	aLock := GtLLockFile on: aJournal rotation rotationLockFile.
	aLock
		createWith: (OrderedDictionary new
				at: 'rotation' put: 'of an image whose clock is a minute ahead';
				at: 'since' put: (DateAndTime now + 1 minute) printString;
				yourself).
	aJournal
		appendOther: 'leaseNoted'
		time: DateAndTime now
		data: Dictionary new.
	self assert: aJournal rotation rotatedFile exists not.
	aJournal rotation rotationLockFile ensureDelete.
	aLock
		createWith: (OrderedDictionary new
				at: 'rotation' put: 'of an image whose clock is a day ahead';
				at: 'since'
					put: (DateAndTime now + GtLJournalRotation rotationLockStaleAge + 1 day) printString;
				yourself).
	aJournal
		appendOther: 'leaseNoted'
		time: DateAndTime now
		data: Dictionary new.
	self assert: aJournal rotation rotatedFile exists.
	self assert: aJournal rotation rotationLockFile exists not.
	self assert: aJournal writeProblems isEmpty.
	^ aJournal
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationNeverMakesTheFolderOfItsJournalAgain [
	"A Delete removes the journal's folder while a line is about to rotate it (here held before the rotation makes its lock). The rotation lock is never made without its folder, so the rotation does not run, the line is refused as the file system refuses it, and the folder is not made again: a journal never creates its folder."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation never makes the folder of its journal again'>
	| aJournal aFolder anAppender anAnswer |
	aJournal := GtLExampleFaultyJournal
			file: FileSystem memory root / 'sessions' / 'session-1' / 'journal.jsonl'.
	aFolder := aJournal file parent.
	aFolder ensureCreateDirectory.
	aJournal
		appendOther: 'leaseTaken'
		time: DateAndTime now
		data: Dictionary new.
	aJournal rotation rotateBytes: 1.
	aJournal hold: #lock in: nil.
	anAppender := self
			fork: [ anAnswer := [ aJournal
						appendOther: 'leaseNoted'
						time: DateAndTime now
						data: Dictionary new.
					'appended' ]
						on: GtLJournalUnavailable
						do: [ :anError | anError return: anError messageText ] ]
			at: Processor activePriority - 1.
	anAppender resume.
	self waitUntil: [ aJournal isHolding ].
	aFolder ensureDeleteAll.
	aJournal releaseHold.
	self waitUntil: [ anAppender isTerminated ].
	self assert: aFolder exists not.
	self assert: (anAnswer beginsWith: 'the file system refused').
	^ aJournal
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationOfTheOldHolderKeepsTheNewHoldersLines [
	"Vm1's append passed the write policy and rotates; the lease moves to vm2 meanwhile, and vm2 admits Y, whose lines go to the current file. vm1's rotation set the current file aside first, so it removes only what it carried: Y keeps its started line and its undo. The journal is filled without rotating, each operation told ended before the next is submitted, and is then set to rotate at its next line but one, so vm1's next operation rotates."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation of the old holder keeps the new holders lines'>
	| anEnvironment aHost aHolder aSecond aFile aFirstJournal aSecondJournal aFirstTarget aSecondTarget aSubmitter aGate aY aReader |
	anEnvironment := self forkingEnvironment.
	aHost := anEnvironment host.
	aSecond := self exampleEnvironmentOn: aHost vmSession: 'vm2'.
	aSecond
		scheduler: GtLForkingScheduler new;
		register: GtLExamplePlanner new.
	aHolder := 'vm1'.
	aSecond noteLeaseHolder: 'vm1'.
	aFile := aHost fileAt: (GtLLocation root: 'journals' path: 'gt-1.jsonl').
	aFirstJournal := GtLExampleFaultyJournal file: aFile.
	aFirstJournal
		writePolicy: [ aHolder = 'vm1' ifTrue: [ nil ] ifFalse: [ aHolder , ' holds the lease' ] ].
	aSecondJournal := GtLJournal file: aFile.
	aSecondJournal
		writePolicy: [ aHolder = 'vm2' ifTrue: [ nil ] ifFalse: [ aHolder , ' holds the lease' ] ].
	aFirstTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: anEnvironment
			journal: aFirstJournal
			factSource: (self factSourceIn: anEnvironment).
	aSecondTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: aSecond
			journal: aSecondJournal
			factSource: (self factSourceIn: aSecond).
	1
		to: 10
		do: [ :each | 
			| anOperation |
			(aFile exists and: [ aFile size > 700 ])
				ifFalse: [ anOperation := anEnvironment runner
							submit: (self
									plan: {'settings'
												-> {{'a'.
															(self value: 'a' on: aHost) ifNil: [ 'v0' ].
															'x'}}}
									on: aFirstTarget).
					self waitForTheEndOf: anOperation ] ].
	self assert: aFile size > 700.
	aFirstJournal rotation rotateBytes: aFile size + 1.
	aFirstJournal hold: #removal in: nil.
	aSubmitter := self
			fork: [ anEnvironment runner
					submit: (self plan: {'settings' -> #(#('b' 'v0' 'v1'))} on: aFirstTarget) ]
			at: 30.
	aSubmitter resume.
	self waitUntil: [ aFirstJournal isHolding ].
	aHolder := 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aGate := self gate.
	aY := aSecond runner
			submit: (self
					plan: {'settings' -> #(#('c' 'v0' 'v2')).
							'gateAfter' -> aGate}
					on: aSecondTarget).
	self waitUntil: [ aY stepRuns last state = #running ].
	aFirstJournal releaseHold.
	self waitUntil: [ aSubmitter isTerminated ].
	aReader := GtLJournal file: aFile.
	self
		assert: ((aReader operationAt: aY id)
				ifNotNil: [ :anOperation | anOperation pendingUndo actions size ])
		equals: 1.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: aY.
	aReader := GtLJournal file: aFile.
	self assert: (aReader operationAt: aY id) state equals: #done.
	self
		assert: (aReader readProblems select: [ :each | each includesSubstring: aY id ]) isEmpty.
	^ aReader
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationThatCannotWorkOutWhatToKeepCarriesTheGenerationWhole [
	"A rotation that cannot work out which lines of its generation to keep (a line it cannot read back as it reads the others) keeps the generation whole: the lines after it are still written, and the pending undo is kept."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation that cannot work out what to keep carries the generation whole'>
	| aTarget aRunner anOpen thePending theAfter |
	aTarget := self faultyTarget: 'gt-1' in: self environment.
	aRunner := aTarget environment runner.
	anOpen := self failedChangeOf: #('b') on: aTarget.
	thePending := self labelsOf: anOpen pendingUndo actions.
	aTarget journal rotation rotateBytes: 1.
	aTarget journal failCarrying.
	theAfter := (1 to: 3)
			collect: [ :each | aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}) ].
	self
		assert: (theAfter collect: [ :each | each state ]) asArray
		equals: #(#done #done #done).
	self assert: aTarget journal writeProblems isEmpty.
	self assert: aTarget journal rotation rotatedFile exists.
	self
		assert: (self labelsOf: (aTarget journal operationAt: anOpen id) pendingUndo actions)
		equals: thePending.
	^ aTarget journal
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationWaitsWhileAnotherImageRotates [
	"While another image rotates the journal (its rotation lock is fresh), a line that would rotate goes to the current file and no generation is made. A lock older than rotationLockStaleAge was left by an image that quit while it rotated: the next line takes it over, rotates and removes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two images never rotate one journal at once'>
	| aTarget aRunner aJournal aLock aFirst aSecond aThird |
	aTarget := self faultyTarget: 'gt-1' in: self environment.
	aRunner := aTarget environment runner.
	aJournal := aTarget journal.
	aFirst := aRunner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aLock := GtLLockFile on: aJournal rotation rotationLockFile.
	aLock
		createWith: (OrderedDictionary new
				at: 'rotation' put: 'of another image';
				at: 'since' put: DateAndTime now printString;
				yourself).
	aJournal rotation rotateBytes: 1.
	aSecond := aRunner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: aSecond state equals: #done.
	self assert: aJournal rotation rotatedFile exists not.
	self assert: aJournal rotation rotatingFile exists not.
	self assert: (aLock contents at: 'rotation') equals: 'of another image'.
	aJournal rotation rotationLockFile ensureDelete.
	aLock
		createWith: (OrderedDictionary new
				at: 'rotation' put: 'of an image that quit';
				at: 'since'
					put: (DateAndTime now - GtLJournalRotation rotationLockStaleAge - 1 minute)
							printString;
				yourself).
	aThird := aRunner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: aThird state equals: #done.
	self assert: aJournal rotation rotatedFile exists.
	self assert: aJournal rotation rotationLockFile exists not.
	self assert: aJournal writeProblems isEmpty.
	self assert: (aJournal operationAt: aThird id) state equals: #done.
	^ aJournal
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> aRotationWhoseLockIsTakenOverBeforeItsFirstRenameChangesNoFile [
	"A rotation stops right after it made its lock, before its first rename (its image froze), and another image takes the lock over meanwhile. The rotation checks that it still holds its lock before each rename, write and removal, so it sets nothing aside and makes no generation: the other rotation owns the files. The line still goes to the current file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two images never rotate one journal at once: a rotation whose lock was taken over renames, writes and removes nothing'>
	| aJournal anAppender |
	aJournal := GtLExampleFaultyJournal
			file: FileSystem memory root / 'journals' / 'gt-1.jsonl'.
	aJournal file parent ensureCreateDirectory.
	aJournal
		appendOther: 'leaseTaken'
		time: DateAndTime now
		data: Dictionary new.
	aJournal rotation rotateBytes: 1.
	aJournal hold: #locked in: nil.
	anAppender := self
			fork: [ aJournal
					appendOther: 'leaseNoted'
					time: DateAndTime now
					data: Dictionary new ]
			at: Processor activePriority - 1.
	anAppender resume.
	self waitUntil: [ aJournal isHolding ].
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'rotation' put: 'of another image';
				at: 'since' put: DateAndTime now printString;
				yourself)
		toFile: aJournal rotation rotationLockFile.
	aJournal releaseHold.
	self waitUntil: [ anAppender isTerminated ].
	self assert: aJournal rotation rotatingFile exists not.
	self assert: aJournal rotation rotatedFile exists not.
	self
		assert: (aJournal file contents lines
				collect: [ :each | (GtLCanonicalJson read: each) at: 'event' ]) asArray
		equals: #('leaseTaken' 'leaseNoted').
	self
		assert: ((GtLLockFile on: aJournal rotation rotationLockFile) contents at: 'rotation')
		equals: 'of another image'.
	^ aJournal
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aStepThatNeverStartedIsDroppedByTheRotation [
	"A step whose stepStarted line the disk refused leaves its undo record without a start; the undo is a hook, which cannot check itself, so only the started filter of the pending rule keeps it from being pending: the operation has nothing pending, its undo never runs, and the rotation, which uses the operation's own pending rule, drops it like any other closed one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a step that never started is dropped by the rotation'>
	| anEnvironment aTarget aJournal anOperation aReader |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aJournal rotation rotateBytes: 1200.
	GtLExampleHookAction hook: 'never-started-do' do: [ :aStep |  ].
	GtLExampleHookAction hook: 'never-started-undo' do: [ :aStep |  ].
	aJournal fail: 'stepStarted' after: 0.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'never-started-do' undo: 'never-started-undo'}).
	self assert: anOperation state equals: #failed.
	self assert: anOperation pendingUndo actions isEmpty.
	self assert: (self countOf: 'never-started-do') equals: 0.
	self assert: (self countOf: 'never-started-undo') equals: 0.
	1
		to: 25
		do: [ :each | 
			anEnvironment runner
				submit: (self
						plan: {'settings'
									-> {{'b'.
												(self value: 'b' on: anEnvironment host) ifNil: [ 'v0' ].
												'w' , each printString}}}
						on: aTarget) ].
	aReader := GtLJournal file: aJournal file.
	self assert: aJournal rotation rotatedFile exists.
	self assert: (aReader operationAt: anOperation id) isNil.
	^ aReader
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> aTargetsJournalIsRequiredAndNeverRecreatesItsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a targets journal is required and never recreates its folder'>
	| anEnvironment aFolder aJournal aTarget aPlan anOperation |
	anEnvironment := self environment.
	aFolder := anEnvironment host
			fileAt: (GtLLocation root: 'sessions' path: 'deleted-session').
	aJournal := GtLJournal file: aFolder / 'journal.jsonl'.
	aTarget := GtLOperationTarget
			id: 'workSession:deleted-session'
			environment: anEnvironment
			journal: aJournal
			factSource: (self factSourceIn: anEnvironment).
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isRefused.
	self
		assert: anOperation reason
		equals: 'the journal cannot be written: its folder deleted-session does not exist, and a journal never creates it'.
	self deny: aFolder exists.
	self assert: anEnvironment runner holders isEmpty.
	aFolder ensureCreateDirectory.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	aJournal targetDeleted.
	aFolder ensureDeleteAll.
	self
		assert: (anEnvironment runner
				submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}))
				isRefused.
	self deny: aFolder exists.
	^ anOperation
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> anAppendSurvivesAnotherImageMovingTheFileAway [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a journal line is written when another image''s rotation moves the journal file away at any moment of the append: the line starts the new file, never a refusal and never an error of the run (on the real disk)'>
	| aFolder theResults |
	aFolder := (FileLocator temp / ('gtl-journal-moved-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	theResults := OrderedCollection new.
	[ 1
		to: 3
		do: [ :aCall | 
			| aFile aMoving aJournal |
			aFile := aFolder / 'journal.jsonl'.
			aFile ensureDelete.
			(aFolder / 'journal.jsonl.moved') ensureDelete.
			aFile
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: '{"x":1}';
						lf ].
			aMoving := GtLExampleVanishingFile
					on: aFile
					movedAwayAtCall: aCall
					of: #size.
			aJournal := GtLJournal file: aMoving.
			aJournal
				appendOther: 'baseline'
				time: DateAndTime now
				data: Dictionary new.
			self assert: aJournal writeProblems isEmpty.
			self assert: aMoving movedFile contents lines equals: #('{"x":1}').
			self assert: aFile contents lines size equals: 1.
			self
				assert: ((STONJSON fromString: aFile contents lines first) at: 'event')
				equals: 'baseline'.
			theResults add: aCall -> aFile contents lines first ] ]
		ensure: [ aFolder ensureDeleteAll ].
	^ theResults
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> anAppendThatFailsAfterItsOpenLeavesNoDescriptorOpen [
	"An append that fails once it opened its file closes it, as one whose operation process is terminated right after the open does: no descriptor of the image is left open. Here the bytes are not bytes, 50 times; the image's open descriptors are listed in /dev/fd. An open before the protected block left one descriptor open per failure."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 an append that fails after it opened its file leaves no descriptor open'>
	| aDirectory aFile theDescriptors aBefore anAfter theFailures |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aDirectory := (FileLocator temp
			/ ('gtl-journal-descriptors-' , UUID new asString36)) asFileReference
			ensureCreateDirectory.
	aFile := aDirectory / 'journal.jsonl'.
	theDescriptors := '/dev/fd' asFileReference.
	[ aFile writeStream close.
	aBefore := theDescriptors children size.
	theFailures := (1 to: 50)
			count: [ :each | 
				[ aFile fileSystem store gtlAppend: nil to: aFile.
				false ] on: Error do: [ :anError | anError return: true ] ].
	anAfter := theDescriptors children size ]
		ensure: [ aDirectory ensureDeleteAll ].
	self assert: theFailures equals: 50.
	self assert: anAfter - aBefore < 10 description: [ (anAfter - aBefore) printString , ' descriptors left open' ].
	^ anAfter - aBefore
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> anEndedLineWithNoReasonOrAReasonOfAnotherTypeStillHasASummary [
	"An ended line of another shape, a failure with no reason or with a reason that is not a string, reads back as an operation whose summary and outcome say what they can: its reason is the text of the value, or none."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a line of another shape is a problem of the reader, never an error of a later reader'>
	| aTarget anOpen aStarted aTime theLines aReading aNoReason aNumber |
	aTarget := self installation.
	anOpen := self failedChangeOf: #('b') on: aTarget.
	aStarted := aTarget journal lines
			detect: [ :each | 
				(each at: 'operation' ifAbsent: [ nil ]) = anOpen id
					and: [ (each at: 'event') = 'started' ] ].
	aTime := DateAndTime now printString.
	theLines := OrderedCollection new.
	#('no-reason' 'number-reason')
		with: #('{"state":"failed"}' '{"reason":5,"state":"failed"}')
		do: [ :anId :aData | 
			| aLine |
			aLine := GtLCanonicalJson read: (GtLCanonicalJson lineOf: aStarted).
			aLine at: 'operation' put: anId.
			((aLine at: 'data') at: 'plan') at: 'id' put: anId.
			theLines
				add: (GtLCanonicalJson lineOf: aLine);
				add: '{"data":' , aData , ',"event":"ended","operation":"' , anId
						, '","seq":2,"step":null,"time":"' , aTime , '"}' ].
	aTarget journal file
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			theLines
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	aReading := (GtLJournal file: aTarget journal file) read.
	aNoReason := aReading operations detect: [ :each | each id = 'no-reason' ].
	aNumber := aReading operations detect: [ :each | each id = 'number-reason' ].
	self assert: aNoReason summary equals: aNoReason label , ' failed'.
	self assert: aNoReason outcome reason isNil.
	self assert: aNumber summary equals: aNumber label , ' failed: 5'.
	self assert: aNumber outcome reason equals: '5'.
	^ aReading
]

{ #category : 'examples - restore' }
GtLOperationJournalExamples >> anOlderRestoreThatWouldMergeLastIsReadAgain [
	"A first reader read the journal while X waited at its gate, then the lease moved and a second reader read it after X ended done. The first merges after the second: its read is of an older generation, so it is discarded, and vm2's ledger answers X done, as the journal does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 an older restore that would merge last is read again'>
	| anEnvironment aFirstTarget aSecond aJournal aSecondTarget aGate anOperation theEnded aFirstRestore aSecondRestore aCopy |
	anEnvironment := self forkingEnvironment.
	aFirstTarget := self installation: 'gt-1' in: anEnvironment.
	aSecond := (self secondLeaseHolderOn: anEnvironment)
			scheduler: GtLForkingScheduler new;
			noteLeaseHolder: 'vm1';
			yourself.
	aJournal := GtLExampleFaultyJournal file: aFirstTarget journal file.
	aSecondTarget := GtLExampleBlockingOperationTarget
			id: 'installation:gt-1'
			environment: aSecond
			journal: aJournal
			factSource: (self factSourceIn: aSecond).
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self
					plan: {'settings' -> #(#('a' 'v0' 'v1')).
							'gateAfter' -> aGate}
					on: aFirstTarget).
	self
		waitUntil: [ anOperation stepRuns size >= 2
				and: [ (anOperation stepRuns at: 2) state = #running ] ].
	theEnded := Set new.
	aFirstRestore := self
			fork: [ aSecondTarget ensureRestored.
				theEnded add: #first ]
			at: 30.
	aJournal hold: #lines in: aFirstRestore.
	aFirstRestore resume.
	self waitUntil: [ aJournal isHolding ].
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	anEnvironment noteLeaseHolder: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aSecondRestore := self
			fork: [ aSecondTarget ensureRestored.
				theEnded add: #second ]
			at: 25.
	aSecondTarget
		restoreHook: [ Processor activeProcess == aSecondRestore
				ifTrue: [ aSecondTarget restoreHook: nil.
					aJournal releaseHold ] ].
	aSecondRestore resume.
	self waitUntil: [ theEnded size = 2 ].
	self assert: aSecondTarget isRestored.
	aCopy := aSecond runner operationAt: anOperation id.
	self assert: aCopy state equals: #done.
	self
		assert: ((GtLJournal file: aJournal file) operationAt: anOperation id) state
		equals: #done.
	^ aCopy
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> journalObjectsAppendingToOneFileAtOnceLoseNoLine [
	"Three journal objects append to one file on disk at once, as an image that froze inside an append and the image that holds the lease now would, while a process of higher priority wakes every millisecond, so that each writer is preempted often. Each line is one write of the system at the end of the file (GtLAtomicFile>>#append:): every line of each is read back whole, once. A write that moved to the end, then wrote, lost lines another writer wrote in between."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two journal objects that append to one file at once lose no line and write none inside another'>
	| aDirectory aFile theWriters isStopping aTicker theLines |
	aDirectory := (FileLocator temp
			/ ('gtl-journal-appends-' , UUID new asString36)) asFileReference
			ensureCreateDirectory.
	aFile := aDirectory / 'gt-1.jsonl'.
	isStopping := false.
	theWriters := #().
	[ aTicker := self
			fork: [ [ isStopping ] whileFalse: [ (Delay forMilliseconds: 1) wait ] ]
			at: Processor activePriority + 1.
	aTicker resume.
	theWriters := (1 to: 3)
			collect: [ :aWriter | 
				| aJournal |
				aJournal := GtLJournal file: aFile.
				self
					fork: [ 1
							to: 300
							do: [ :anIndex | 
								aJournal
									appendOther: 'appended'
									time: DateAndTime now
									data: (OrderedDictionary new
											at: 'writer' put: aWriter;
											at: 'line' put: anIndex;
											yourself) ] ]
					at: Processor activePriority - 1 ].
	theWriters do: [ :each | each resume ].
	self waitUntil: [ theWriters allSatisfy: [ :each | each isTerminated ] ].
	theLines := aFile contents lines
			collect: [ :each | (GtLCanonicalJson read: each) at: 'data' ] ]
		ensure: [ isStopping := true.
			theWriters do: [ :each | GtLProcessTerminator terminate: each ].
			aDirectory ensureDeleteAll ].
	self assert: theLines size equals: 900.
	self
		assert: (theLines collect: [ :each | (each at: 'writer') -> (each at: 'line') ]) asSet
				size
		equals: 900.
	^ theLines
]

{ #category : 'examples - journal' }
GtLOperationJournalExamples >> theJournalReadsTornOrphanAndDuplicateLines [
	"A line repeated as it is (a rotation interrupted after its copy) is read once, silently; a second seq 1 that differs is a second operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 the journal reads torn orphan and duplicate lines'>
	| anEnvironment aTarget aFirst aSecond aFile theOperations |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFirst := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aFile := aTarget journal file.
	aFile
		writeStreamDo: [ :s | 
			s
				setToEnd;
				nextPutAll: '{"operation":"launcher-vm1-9","seq":1,"ev' ].
	aSecond := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	aFile
		writeStreamDo: [ :s | 
			s setToEnd.
			s
				nextPutAll: (GtLCanonicalJson
						lineOf: (aFirst events last asDictionary copy
								at: 'operation' put: 'launcher-vm0-7';
								yourself));
				lf.
			s
				nextPutAll: (GtLCanonicalJson
						lineOf: (aFirst events first asDictionary copy
								at: 'time' put: (DateAndTime now + 1 hour) printString;
								yourself));
				lf.
			s
				nextPutAll: (GtLCanonicalJson lineOf: aSecond events last asDictionary);
				lf ].
	theOperations := aTarget journal operations.
	self
		assert: (theOperations collect: [ :each | each state ]) asArray
		equals: #(#done #done #done #interrupted).
	self
		assert: aTarget journal readProblems asArray
		equals: {'line ' , (aFirst events size + 1) printString , ' is not JSON (a torn line?)'.
				'the id ' , aFirst id
					, ' was used again: its second operation is read apart'.
				'the operation launcher-vm0-7 has events but no started line: its plan is unknown'}.
	^ theOperations
]

{ #category : 'examples - rotation' }
GtLOperationJournalExamples >> twoImagesNeverRotateOneJournalAtOnce [
	"Seed 2321578 of the invariant checker. Vm1's append passed the write policy and began a rotation; vm1 stops inside it once it worked out what to carry (it froze), the lease moves to vm2, and vm2 admits Y, whose lines would rotate the journal again and again. A rotation runs only while it holds the journal's rotation lock, so vm2's lines go to the current file meanwhile, and once vm1 goes on its rotation removes only what it carried: a reader finds Y with its undo, and vm1's operation Z. Two rotations at once removed each other's generation, and the lines of the open operations were lost."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two images never rotate one journal at once'>
	| anEnvironment aHost aHolder aSecond aFile aFirstJournal aSecondJournal aFirstTarget aSecondTarget aZ aSubmitter aGate aY aReader |
	anEnvironment := self forkingEnvironment.
	aHost := anEnvironment host.
	aSecond := self exampleEnvironmentOn: aHost vmSession: 'vm2'.
	aSecond
		scheduler: GtLForkingScheduler new;
		register: GtLExamplePlanner new.
	aHolder := 'vm1'.
	aSecond noteLeaseHolder: 'vm1'.
	aFile := aHost fileAt: (GtLLocation root: 'journals' path: 'gt-1.jsonl').
	aFirstJournal := GtLExampleFaultyJournal file: aFile.
	aFirstJournal
		writePolicy: [ aHolder = 'vm1' ifTrue: [ nil ] ifFalse: [ aHolder , ' holds the lease' ] ].
	aSecondJournal := GtLJournal file: aFile.
	aSecondJournal
		writePolicy: [ aHolder = 'vm2' ifTrue: [ nil ] ifFalse: [ aHolder , ' holds the lease' ] ].
	aFirstTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: anEnvironment
			journal: aFirstJournal
			factSource: (self factSourceIn: anEnvironment).
	aSecondTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: aSecond
			journal: aSecondJournal
			factSource: (self factSourceIn: aSecond).
	self
		waitForTheEndOf: (anEnvironment runner
				submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aFirstTarget)).
	aFirstJournal rotation rotateBytes: aFile size + 1.
	aSecondJournal rotation rotateBytes: 300.
	aFirstJournal hold: #carried in: nil.
	aSubmitter := self
			fork: [ aZ := anEnvironment runner
						submit: (self plan: {'settings' -> #(#('b' 'v0' 'v2'))} on: aFirstTarget) ]
			at: 30.
	aSubmitter resume.
	self waitUntil: [ aFirstJournal isHolding ].
	aHolder := 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aGate := self gate.
	aY := aSecond runner
			submit: (self
					plan: {'settings' -> #(#('c' 'v0' 'v3')).
							'gateAfter' -> aGate}
					on: aSecondTarget).
	self waitUntil: [ aY stepRuns last state = #running ].
	aFirstJournal releaseHold.
	self
		waitUntil: [ aSubmitter isTerminated and: [ aZ notNil and: [ aZ isEnded ] ] ].
	aReader := GtLJournal file: aFile.
	self
		assert: ((aReader operationAt: aY id)
				ifNotNil: [ :anOperation | anOperation pendingUndo actions size ])
		equals: 1.
	self assert: (aReader operationAt: aZ id) notNil.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: aY.
	aReader := GtLJournal file: aFile.
	self assert: (aReader operationAt: aY id) state equals: #done.
	self assert: aFirstJournal rotation rotationLockFile exists not.
	^ aReader
]
