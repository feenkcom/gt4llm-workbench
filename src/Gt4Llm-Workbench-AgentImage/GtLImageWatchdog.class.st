"
I watch an agent image from inside, so that a busy or stuck image can be told from a dead one and its busy process interrupted.

One sampler process per watched priority ({{gtMethod:GtLImageWatchdog class>>#watchedPriorities}}: the MCP requests' and the UI's) notes when it last ran, and one writer just below the timer's priority writes pulse.json ({{gtClass:GtLImagePulse}}) with those times every {{gtMethod:GtLImageWatchdog class>>#period}}. A fresh pulse with an old level means a process keeps that level from running, and the pulse names it; no fresh pulse means the image runs no Smalltalk at all. A write that fails does not end the pulse: the next pulse says what failed.

The workbench image asks for an interrupt through a file ({{gtMethod:GtLImageWatchdog class>>#requestInterruptIn:vmSessionId:}}), which my writer reads at its priority, where a busy process cannot keep it from running. I then suspend the busy process, report it in interrupt-report.json ({{gtClass:GtLInterruptedProcess}}), and resume or terminate it on request ({{gtMethod:GtLImageWatchdog>>#resumeInterrupted}}, {{gtMethod:GtLImageWatchdog>>#terminateInterrupted}}). A request of an earlier VM session suspends nothing, and one of a newer format ({{gtMethod:GtLImageWatchdog class>>#interruptRequestFormat}}) is deleted unanswered.

{{gtClass:GtLAgentImageStartup}} starts and stops me. My processes belong to their VM session: a snapshot brings them back in the next one, where they end at once.
"
Class {
	#name : 'GtLImageWatchdog',
	#superclass : 'Object',
	#instVars : [
		'sessionDirectory',
		'vmSessionId',
		'lastRuns',
		'processes',
		'failure',
		'interrupted'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'describing' }
GtLImageWatchdog class >> descriptionOf: aProcess [
	aProcess ifNil: [ ^ nil ].
	^ OrderedDictionary new
		at: 'name' put: aProcess name asString;
		at: 'priority' put: aProcess priority;
		at: 'frames' put: (self framesOf: aProcess);
		yourself
]

{ #category : 'describing' }
GtLImageWatchdog class >> framesOf: aProcess [
	| theFrames aContext |
	theFrames := OrderedCollection new.
	aContext := aProcess suspendedContext.
	[ aContext notNil and: [ theFrames size < 8 ] ]
		whileTrue: [ theFrames add: aContext printString.
			aContext := aContext sender ].
	^ theFrames asArray
]

{ #category : 'accessing' }
GtLImageWatchdog class >> interruptRequestFileName [
	^ 'interrupt-request.json'
]

{ #category : 'accessing' }
GtLImageWatchdog class >> interruptRequestFormat [
	"Written by the workbench image, read and deleted by the watchdog; a request of a newer format is not answered."

	<gtLJsonFormat: #record>
	^ GtLFileFormat named: self interruptRequestFileName version: 1
]

{ #category : 'accessing' }
GtLImageWatchdog class >> period [
	^ 2 seconds
]

{ #category : 'interrupting' }
GtLImageWatchdog class >> requestInterruptIn: aSessionDirectory vmSessionId: anId [
	"The workbench image asks through a file: the watchdog's writer reads it from the timer's priority, where a busy process cannot keep it from running, while a channel request would wait behind that process."

	self interruptRequestFormat
		write: (OrderedDictionary new
				at: 'vmSessionId' put: anId;
				yourself)
		toFile: aSessionDirectory / self interruptRequestFileName
]

{ #category : 'instance creation' }
GtLImageWatchdog class >> sessionDirectory: aDirectory [
	^ self new setSessionDirectory: aDirectory
]

{ #category : 'accessing' }
GtLImageWatchdog class >> watchedPriorities [
	"The MCP requests' priority and the UI's."

	^ #(24 40)
]

{ #category : 'accessing' }
GtLImageWatchdog class >> writerPriority [
	"Just below the timer: a busy process at any priority up to this one cannot stop the pulse."

	^ Processor timingPriority - 1
]

{ #category : 'interrupting' }
GtLImageWatchdog >> answerInterruptRequest [
	"Only a request of this VM session counts: one left by an earlier VM session must not suspend anything at the next start. A request of a newer format is deleted unanswered, and so is one that cannot be read (a torn write): the next pulse says so (failure), and the workbench image can ask again."

	| aFile aReading |
	aFile := sessionDirectory / self class interruptRequestFileName.
	aFile exists ifFalse: [ ^ self ].
	aReading := [ self class interruptRequestFormat readFile: aFile ]
			on: Error
			do: [ :anError | 
				aFile ensureDelete.
				failure := 'interrupt: the request could not be read and was deleted: '
						, anError messageText asString.
				^ self ].
	aFile ensureDelete.
	aReading isNewer ifTrue: [ ^ self ].
	(aReading dictionary at: 'vmSessionId' ifAbsent: [ nil ]) = vmSessionId
		ifTrue: [ self interruptBusyProcess ]
]

{ #category : 'interrupting' }
GtLImageWatchdog >> answerInterruptRequestSafely [
	"A request that cannot be answered must not end the pulse."

	[ self answerInterruptRequest ]
		on: Error
		do: [ :anError | failure := 'interrupt: ' , anError messageText asString ]
]

{ #category : 'accessing' }
GtLImageWatchdog >> descriptionOf: aProcess [
	^ self class descriptionOf: aProcess
]

{ #category : 'interrupting' }
GtLImageWatchdog >> endInterruptedBy: aBlock named: aVerb [
	| aProcess |
	aProcess := interrupted ifNil: [ ^ 'no interrupted process' ].
	interrupted := nil.
	(sessionDirectory / GtLInterruptedProcess fileName) ensureDelete.
	aBlock value: aProcess.
	^ aVerb , ' ' , aProcess name asString
]

{ #category : 'accessing' }
GtLImageWatchdog >> failure [
	^ failure
]

{ #category : 'running' }
GtLImageWatchdog >> forkSamplerAt: aPriority index: anIndex [
	^ [ [ [ self isInItsVmSession ]
		whileTrue: [ lastRuns at: anIndex put: DateAndTime now.
			(Delay forMilliseconds: 500) wait ] ]
		on: Error
		do: [ :anError | 
			failure := 'sampler ' , aPriority printString , ': '
					, anError messageText asString ] ]
		forkAt: aPriority
		named: 'GtL watchdog sampler ' , aPriority printString
]

{ #category : 'running' }
GtLImageWatchdog >> forkWriter [
	^ [ [ [ self isInItsVmSession ]
		whileTrue: [ self writePulseSafely.
			self answerInterruptRequestSafely.
			self class period wait ] ]
		on: Error
		do: [ :anError | failure := 'pulse loop: ' , anError messageText asString ] ]
		forkAt: self class writerPriority
		named: 'GtL watchdog pulse'
]

{ #category : 'views' }
GtLImageWatchdog >> gtWatchdogFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Watchdog';
		priority: 10;
		items: [ self summaryRows ];
		column: 'Name'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'interrupting' }
GtLImageWatchdog >> interrupt: aProcess at: aTime [
	aProcess suspend.
	interrupted := aProcess.
	self reportInterruptOf: (self descriptionOf: aProcess) at: aTime
]

{ #category : 'interrupting' }
GtLImageWatchdog >> interruptBusyProcess [
	"While a watched level starves, the process this writer preempted is the one that keeps it from running (see pulse)."

	| aProcess aNow |
	aProcess := Processor preemptedProcess.
	aNow := DateAndTime now.
	((self pulse starvedLevelsAt: aNow after: self class period * 2) notEmpty
		and: [ self mayInterrupt: aProcess ])
		ifFalse: [ ^ self reportInterruptOf: nil at: aNow ].
	self interrupt: aProcess at: aNow
]

{ #category : 'accessing' }
GtLImageWatchdog >> interrupted [
	^ interrupted
]

{ #category : 'testing' }
GtLImageWatchdog >> isInItsVmSession [
	^ vmSessionId = Smalltalk session id asString
]

{ #category : 'accessing' }
GtLImageWatchdog >> levels [
	| aDictionary |
	aDictionary := OrderedDictionary new.
	self class watchedPriorities
		doWithIndex: [ :aPriority :anIndex | aDictionary at: aPriority put: (lastRuns at: anIndex) ].
	^ aDictionary
]

{ #category : 'interrupting' }
GtLImageWatchdog >> mayInterrupt: aProcess [
	"Never the idle process, a process at the writer's priority or above, or one of the watchdog's own."

	^ aProcess notNil
		and: [ aProcess priority > Processor lowestPriority
				and: [ aProcess priority < self class writerPriority
						and: [ (processes includes: aProcess) not ] ] ]
]

{ #category : 'accessing' }
GtLImageWatchdog >> processes [
	^ processes
]

{ #category : 'accessing' }
GtLImageWatchdog >> pulse [
	"While a watched level starves, the process this writer preempted is the one that keeps it from running."

	| aNow aPulse |
	aNow := DateAndTime now.
	aPulse := GtLImagePulse
			vmSessionId: vmSessionId
			writtenAt: aNow
			levels: self levels.
	(aPulse starvedLevelsAt: aNow after: self class period * 2)
		ifNotEmpty: [ aPulse busyProcess: (self descriptionOf: Processor preemptedProcess) ].
	aPulse writeProblem: failure.
	^ aPulse
]

{ #category : 'interrupting' }
GtLImageWatchdog >> reportInterruptOf: aDescription at: aTime [
	(GtLInterruptedProcess
		description: aDescription
		at: aTime
		vmSessionId: vmSessionId) writeToDirectory: sessionDirectory
]

{ #category : 'interrupting' }
GtLImageWatchdog >> resumeInterrupted [
	^ self endInterruptedBy: [ :aProcess | aProcess resume ] named: 'resumed'
]

{ #category : 'initialization' }
GtLImageWatchdog >> setSessionDirectory: aDirectory [
	sessionDirectory := aDirectory.
	vmSessionId := Smalltalk session id asString.
	lastRuns := Array
			new: self class watchedPriorities size
			withAll: DateAndTime now.
	processes := OrderedCollection new
]

{ #category : 'running' }
GtLImageWatchdog >> start [
	self class watchedPriorities
		doWithIndex: [ :aPriority :anIndex | processes add: (self forkSamplerAt: aPriority index: anIndex) ].
	processes add: self forkWriter
]

{ #category : 'running' }
GtLImageWatchdog >> stop [
	processes do: [ :each | GtLProcessTerminator terminate: each ].
	processes removeAll
]

{ #category : 'views' }
GtLImageWatchdog >> summaryRows [
	"What a person asks of the watchdog: does it run, when each watched level last ran, which process it holds suspended, what failed."

	| theRows aNow |
	aNow := DateAndTime now.
	theRows := OrderedCollection new.
	theRows
		add: 'Running'
				-> ((processes notEmpty
						and: [ processes allSatisfy: [ :each | each isTerminated not ] ])
						ifTrue: [ 'yes, ' , processes size printString , ' processes' ]
						ifFalse: [ 'no' ]);
		add: 'VM session'
				-> (self isInItsVmSession
						ifTrue: [ 'this one' ]
						ifFalse: [ 'an earlier one: its processes end at once' ]).
	self levels
		keysAndValuesDo: [ :aPriority :aTime | 
			theRows
				add: ('Priority ' , aPriority printString , ' last ran')
						-> ((aNow - aTime) humanReadablePrintString , ' ago') ].
	theRows
		add: 'Suspended'
				-> (interrupted
						ifNil: [ 'none' ]
						ifNotNil: [ :aProcess | aProcess name asString , ' at priority ' , aProcess priority printString ]);
		add: 'Failure' -> (failure ifNil: [ 'none' ]);
		add: 'Session folder' -> sessionDirectory fullName.
	^ theRows
]

{ #category : 'interrupting' }
GtLImageWatchdog >> terminateInterrupted [
	^ self
		endInterruptedBy: [ :aProcess | GtLProcessTerminator terminate: aProcess ]
		named: 'terminated'
]

{ #category : 'running' }
GtLImageWatchdog >> writePulse [
	self pulse writeToDirectory: sessionDirectory
]

{ #category : 'pulse' }
GtLImageWatchdog >> writePulseSafely [
	"A write that fails (a vanished folder, a full disk) must not end the pulse; the next pulse written says what failed, then the failure is cleared."

	[ self writePulse.
	failure := nil ]
		on: Error
		do: [ :anError | failure := 'pulse: ' , anError description ]
]
