"
I decide where the admitted operations and the background work of an operation environment run: in the caller, in a process of their own, or as an example drives them.

Every operation environment has one of me ({{gtMethod:GtLOperationEnvironment>>#scheduler}}), and its runner schedules each admitted operation through me ({{gtMethod:GtLOperationScheduler>>#schedule:}}). {{gtClass:GtLInlineScheduler}} runs work in the caller (the agent image's startup, most examples); {{gtClass:GtLForkingScheduler}} runs each operation and each piece of background work in a process of its own (the workbench). The examples have schedulers that run operations step by step or later, so they can drive concurrency deterministically.

What I give:
- {{gtMethod:GtLOperationScheduler>>#schedule:}} runs an admitted operation, through {{gtMethod:GtLOperationScheduler>>#run:}}, so an error that escapes its run ends it failed with that error under every scheduler;
- {{gtMethod:GtLOperationScheduler>>#promiseOf:named:}} runs background work that ends with a value, and answers a GT promise of it (rejected with the error the work signalled), so a caller reacts with then: instead of waiting;
- {{gtMethod:GtLOperationScheduler>>#backgroundProcessFor:named:}} gives a process for background work that needs its process (a probe the monitor may stop), or nil when the work runs in the caller;
- {{gtMethod:GtLOperationScheduler>>#newProcessFor:named:}} always gives a process, for what must run beside its caller (the end of an operation whose process was terminated).
My processes run at my {{gtMethod:GtLOperationScheduler>>#priority}}: below the servers that answer clients and the UI, or the workbench's background priority.
"
Class {
	#name : 'GtLOperationScheduler',
	#superclass : 'Object',
	#instVars : [
		'priority'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'scheduling' }
GtLOperationScheduler >> backgroundProcessFor: aBlock named: aString [
	"A suspended process for background work, or nil when I run background work in the caller."

	^ nil
]

{ #category : 'views' }
GtLOperationScheduler >> backgroundWorkText [
	^ 'in the caller'
]

{ #category : 'views' }
GtLOperationScheduler >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 5;
		question: 'Where do the operations and the background work I schedule run, and at which priority?';
		items: [ {'Scheduler' -> self printString.
				'Operations run' -> self operationsRunText.
				'Background work runs' -> self backgroundWorkText.
				'Priority' -> self priority printString} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'scheduling' }
GtLOperationScheduler >> newProcessFor: aBlock named: aString [
	"A suspended process at my priority, for what must run beside its caller (the end of a terminated operation, a probe the monitor may stop)."

	^ aBlock newProcess
		priority: self priority;
		name: aString;
		yourself
]

{ #category : 'views' }
GtLOperationScheduler >> operationsRunText [
	^ 'as the example that owns me drives them'
]

{ #category : 'accessing' }
GtLOperationScheduler >> priority [
	"The priority of my processes: below the servers that answer clients and the UI, unless a client sets it (priority:)."

	^ (priority ifNil: [ Processor userBackgroundPriority - 10 ]) value
]

{ #category : 'accessing' }
GtLOperationScheduler >> priority: anIntegerOrBlock [
	"An Integer, or a block that answers it when a process is made (the workbench's background priority, a setting)."

	priority := anIntegerOrBlock
]

{ #category : 'scheduling' }
GtLOperationScheduler >> promiseOf: aBlock named: aString [
	"Background work as a GT promise of aBlock's value, rejected with its error: in my background process, or at once in the caller when I give none. A then: block that fails rejects the promise its then: answered, so a caller that must know chains then:otherwise: (GtLWorkbench>>#inBackground:named:noting:then:)."

	| aPromise aWork |
	aPromise := AsyncManualPromise new.
	aWork := [ | aValue |
		aValue := [ aBlock value ]
				on: Error
				do: [ :anError | anError return: (aPromise rejectWithError: anError) ].
		aPromise isSettled ifFalse: [ aPromise fulfillWithValue: aValue ] ].
	(self backgroundProcessFor: aWork named: aString)
		ifNil: [ aWork value ]
		ifNotNil: [ :aProcess | aProcess resume ].
	^ aPromise
]

{ #category : 'running' }
GtLOperationScheduler >> run: anOperation [
	"Runs anOperation in the active process. An error that escapes its run ends it failed with that error (GtLOperation>>#endFailedBy:), before run's ensure: ends it once; nothing escapes to the caller nor to the bottom of a process."

	[ anOperation run ]
		on: Error
		do: [ :anError | 
			anOperation endFailedBy: anError.
			anError return: nil ]
]

{ #category : 'scheduling' }
GtLOperationScheduler >> schedule: anOperation [
	"Runs anOperation (GtLOperation>>#run): in the caller, in a process of its own, or as an example drives it."

	self subclassResponsibility
]
