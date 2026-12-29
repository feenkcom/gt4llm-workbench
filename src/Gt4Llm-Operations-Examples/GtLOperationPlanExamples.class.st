"
I test plans and their typed records: a plan is data, and what it holds reads back as it was written.

They cover:
- confirmation: a destructive plan, or one that loses work, runs only when that plan's digest is confirmed ({{gtMethod:GtLOperationPlanExamples>>#aPlanThatLosesWorkRunsOnlyWhenThatPlanIsConfirmed}})
- staleness across a restart: a plan shown before another operation ran is stale, also in the next VM session
- facts: a value made by one operation reaches the next as a fact, while an output reference names an earlier step of the same plan only ({{gtMethod:GtLOperationPlanExamples>>#aValueThatCrossesOperationsIsAFact}})
- typed records: a record reads back by its type per role, with its type version, and keeps a key its class does not read
- unknown records: a record that names a class but no type, or a type no loaded class has, reads back unresolved and never runs ({{gtMethod:GtLOperationPlanExamples>>#anUnknownActionReadsBackUnresolvedAndDoesNotRun}})
- a client's type needs a vendor.name namespace

{{gtExample:GtLOperationPlanExamples>>#aPlanThatLosesWorkRunsOnlyWhenThatPlanIsConfirmed|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLOperationPlanExamples>>#anUnknownActionReadsBackUnresolvedAndDoesNotRun|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLOperationPlanExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Plans',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Plans'
}

{ #category : 'examples - admission' }
GtLOperationPlanExamples >> aDestructivePlanNeedsAConfirmation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a destructive plan needs a confirmation'>
	| anEnvironment aTarget aPlan aRefused anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aPlan beDestructive.
	self assert: aPlan needsConfirmation.
	aRefused := anEnvironment runner submit: aPlan.
	self assert: aRefused reason equals: 'Example needs a confirmation: it is destructive'.
	anOperation := anEnvironment runner
			submit: aPlan
			confirmed: aPlan digest
			requester: nil
			cause: nil
			parent: nil.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationPlanExamples >> aLossIsTheWorkOfATargetAndAProcessWhateverItsText [
	"What a step loses is a value (GtLLoss): the work, the target and the process (pid and start time) it is of. Two losses are the same when those are; their texts may differ. A plan lists each loss once, and the digest of the plan covers them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a loss is what is lost, of which target and process: compared by those, shown once'>
	| aLoss theSame anotherProcess anotherTarget aPlan aTarget |
	aLoss := GtLLoss
			what: 'unsaved work'
			of: 'workSession:a'
			process: (GtLProcessIdentity pid: 101 startTime: 'Mon 09:00')
			text: 'the unsaved work of the image of A (pid 101)'.
	theSame := GtLLoss
			what: 'unsaved work'
			of: 'workSession:a'
			process: (GtLProcessIdentity pid: 101 startTime: 'Mon 09:00')
			text: 'what A has not saved'.
	anotherProcess := GtLLoss
			what: 'unsaved work'
			of: 'workSession:a'
			process: (GtLProcessIdentity pid: 101 startTime: 'Mon 10:00')
			text: aLoss text.
	anotherTarget := GtLLoss
			what: 'unsaved work'
			of: 'workSession:b'
			process: (GtLProcessIdentity pid: 101 startTime: 'Mon 09:00')
			text: aLoss text.
	self assert: aLoss equals: theSame.
	self assert: aLoss hash equals: theSame hash.
	self deny: aLoss = anotherProcess.
	self deny: aLoss = anotherTarget.
	self assert: (GtLLoss fromRecord: aLoss asRecord) equals: aLoss.
	self assert: (GtLLoss fromRecord: aLoss asRecord) text equals: aLoss text.
	aTarget := self installation: 'gt-1' in: self environment.
	aPlan := self
			planOn: aTarget
			with: {GtLExampleSatisfiedAction new.
					GtLExampleSatisfiedAction new}.
	aPlan steps first beLosing: aLoss.
	aPlan steps second beLosing: theSame.
	self assert: aPlan losses equals: {aLoss}.
	self assert: aPlan needsConfirmation.
	self assert: (GtLPlan fromRecord: aPlan asRecord) losses equals: {aLoss}.
	^ aLoss
]

{ #category : 'examples - restart' }
GtLOperationPlanExamples >> aPlanStaleInOneVmSessionIsStaleInTheNext [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan stale in one VM session is stale in the next'>
	| aFirst aTarget aPlan anOther aSecond aRestarted aRefused |
	aFirst := self environment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	anOther := aFirst runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self assert: anOther isDone.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aSecond register: GtLExamplePlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	self assert: aRestarted epoch equals: aTarget epoch.
	aRefused := aSecond runner submit: (GtLPlan fromRecord: aPlan asRecord).
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	^ aRefused
]

{ #category : 'examples - admission' }
GtLOperationPlanExamples >> aPlanThatLosesWorkRunsOnlyWhenThatPlanIsConfirmed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a plan that loses work runs only when that plan is confirmed'>
	| anEnvironment aTarget aPlan aRefused anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aPlan steps first beLosingWork: '2 commits not pushed in gt4llm'.
	self assert: aPlan needsConfirmation.
	aRefused := anEnvironment runner submit: aPlan.
	self
		assert: aRefused reason
		equals: 'Example needs a confirmation: ' , aPlan steps first label
				, ': 2 commits not pushed in gt4llm'.
	self assert: aRefused outcome kind equals: #refused.
	self assert: aRefused outcome reason equals: aRefused reason.
	anOperation := anEnvironment runner
			submit: aPlan
			confirmed: aPlan digest
			requester: 'mcp: deleteWorkSession'
			cause: nil
			parent: nil.
	self assert: anOperation isDone.
	self assert: anOperation requester equals: 'mcp: deleteWorkSession'.
	^ anOperation
]

{ #category : 'examples - records' }
GtLOperationPlanExamples >> aRecordWithAClassButNoTypeReadsBackUnresolved [
	"A persisted action names a stable type; a record that only names a class is not read as that class."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a record with a class but no type reads back unresolved'>
	| anAction |
	anAction := GtLAction
			fromRecord: (GtLCanonicalJson read: '{"class":"GtLExampleFailAction","message":"x"}').
	self assert: anAction class equals: GtLUnresolvedAction.
	self
		assert: anAction recordLine
		equals: '{"class":"GtLExampleFailAction","message":"x"}'.
	^ anAction
]

{ #category : 'examples' }
GtLOperationPlanExamples >> aTypeWithoutANamespaceIsAProblemOutsideTheBuiltInPackages [
	"A client's type needs a vendor.name namespace. Which packages are built in is the caller's: the generic record types know none, so the same class is a problem until its package is named."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a client type without a vendor.name namespace is a problem; the generic record types know no built-in package, the caller names them'>
	| theProblems |
	self assert: GtLRecordTypes new builtInPackageNames isEmpty.
	theProblems := GtLRecordTypes new nameProblemsIn: #exampleHook.
	self
		assert: theProblems
		equals: #('exampleHook: GtLExampleOtherRoleBlockAction is a client class: its type ''block'' needs a vendor.name namespace').
	self
		assert: ((GtLRecordTypes new builtInPackageNames: {GtLExampleOtherRoleBlockAction package name}) nameProblemsIn: #exampleHook)
		equals: #().
	^ theProblems
]

{ #category : 'examples' }
GtLOperationPlanExamples >> aValueThatCrossesOperationsIsAFact [
	"A value made by one operation reaches the next one as a fact: persisted by the first, read into the basis of the second plan, held there as a literal. An output reference names an earlier step of the same plan only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a value that crosses operations is a fact'>
	| anEnvironment aTarget aSource aResult aFacts aPlan aPrompt aStale |
	anEnvironment := self environment.
	aResult := GtLLocation root: 'images' path: 'gt-1/setup-result.json'.
	aSource := GtLBlockFactSource new.
	aSource at: 'setupResult' put: [ (anEnvironment host readJson: aResult) ifNotNil: [ :aDictionary | aDictionary at: 'result' ] ].
	aTarget := self installation: 'gt-1' in: anEnvironment facts: aSource.
	self
		assert: (anEnvironment runner
				submit: (self
						planOn: aTarget
						with: {GtLExampleWriteJsonAction file: aResult contents: (Dictionary new at: 'result' put: 'the tests pass'; yourself)})) isDone.
	aFacts := aTarget facts.
	aPrompt := 'The setup said: ' , (aFacts at: 'setupResult').
	aPlan := self
			planOn: aTarget
			with: {GtLExampleWriteJsonAction
						file: (GtLLocation root: 'images' path: 'gt-1/prompt.json')
						contents: (Dictionary new at: 'prompt' put: aPrompt; yourself)}.
	aPlan basis: aFacts basis.
	self assert: ((aPlan asRecord at: 'basis') at: 'setupResult') equals: 'the tests pass'.
	anEnvironment host writeJson: (Dictionary new at: 'result' put: 'the tests fail'; yourself) to: aResult.
	aStale := anEnvironment runner submit: aPlan.
	self assert: (aStale reason beginsWith: 'the plan is stale: ').
	self assert: (aStale reason includesSubstring: 'setupResult').
	self
		should: [ aPlan add: (GtLExampleWriteJsonAction file: aResult contents: (GtLOutputReference step: 2 key: 'port')) ]
		raise: Error.
	^ aStale
]

{ #category : 'examples - records' }
GtLOperationPlanExamples >> anUnknownActionIsOneUnresolvedActionOnBothReadPaths [
	"A plan reads its actions with GtLAction class>>#fromRecord:role:, a spec its startup steps through the record types: both answer the role's unresolved record, an action that keeps its record and says why."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a record of an action role that no class reads is one unresolved action on every read path: it keeps its record verbatim, says why and never runs'>
	| aRecord theReads |
	aRecord := GtLCanonicalJson
			read: '{"type":"vendor.snapshotVm","parameters":{"vm":"a"}}'.
	theReads := {GtLAction fromRecord: aRecord.
			GtLRecordTypes new recordFrom: aRecord role: #action.
			GtLAction fromSpecDictionary: aRecord role: #action}.
	self
		assert: (theReads collect: [ :each | each class ]) asSet asArray
		equals: {GtLUnresolvedAction}.
	self
		assert: (theReads collect: [ :each | each reason ]) asSet asArray
		equals: #(#unknownType).
	self assert: (theReads allSatisfy: [ :each | each asSpecDictionary = aRecord ]).
	self assert: (theReads second problem includesSubstring: 'vendor.snapshotVm').
	^ theReads
]

{ #category : 'examples - records' }
GtLOperationPlanExamples >> anUnknownActionReadsBackUnresolvedAndDoesNotRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 an unknown action reads back unresolved and does not run'>
	| anEnvironment aTarget anAction anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anAction := GtLAction
			fromRecord: (GtLCanonicalJson
					read: '{"type":"vendor.snapshotVm","version":1,"parameters":{"vm":"a"}}').
	self assert: anAction class equals: GtLUnresolvedAction.
	self
		assert: anAction recordLine
		equals: '{"parameters":{"vm":"a"},"type":"vendor.snapshotVm","version":1}'.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {anAction}).
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation stepRuns first message
		equals: 'no loaded action reads the type ''vendor.snapshotVm'''.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationPlanExamples >> anUnknownKeyOfARecordIsKept [
	"A key of a typed record that its class does not read is kept and written back after the class's own keys, so a record read back keeps its digest."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an unknown key of a record is kept'>
	| aRecord anAction |
	aRecord := OrderedDictionary new
			at: 'type' put: 'example.copyFile';
			at: 'source' put: 'a.txt';
			at: 'version' put: '1.2';
			at: 'futureKey' put: 42;
			yourself.
	anAction := GtLAction fromRecord: aRecord.
	self assert: anAction class equals: GtLExampleCopyAction.
	self assert: (anAction asRecord at: 'futureKey') equals: 42.
	self
		assert: (GtLCanonicalJson lineOf: anAction asRecord)
		equals: (GtLCanonicalJson lineOf: (GtLCanonicalJson canonical: aRecord)).
	^ anAction
]

{ #category : 'examples' }
GtLOperationPlanExamples >> recordsAreTypedPerRoleWithTypeVersions [
	"Records are typed records: types per role, a typeVersion key (so a parameter may be named version) written only above version 1, a newer typeVersion unresolved."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 records are typed per role with type versions; a record of a newer type version is unresolved'>
	| anAction aRecord aNewer |
	self
		assert: (GtLRecordTypes new
				classFor: {'type' -> 'block'} asDictionary
				role: #exampleHook
				ifNone: [ :aReason | nil ])
		equals: GtLExampleOtherRoleBlockAction.
	self
		assert: (GtLRecordTypes new
				classFor: {'type' -> 'block'} asDictionary
				role: #action
				ifNone: [ :aReason | nil ]) isNil.
	anAction := GtLExampleCopyAction
			with: (Dictionary new
					at: 'source' put: 'a.txt';
					at: 'version' put: '1.2';
					yourself).
	aRecord := anAction asRecord.
	self assert: (aRecord includesKey: 'typeVersion') not.
	self assert: (aRecord at: 'version') equals: '1.2'.
	self assert: (GtLAction fromRecord: aRecord) equals: anAction.
	self
		assert: (GtLAction
				fromRecord: (aRecord copy
						at: 'typeVersion' put: 1;
						yourself))
		equals: anAction.
	aNewer := GtLAction
			fromRecord: (aRecord copy
					at: 'typeVersion' put: 2;
					yourself).
	self assert: aNewer class equals: GtLUnresolvedAction.
	self assert: (GtLExampleCopyAction jsonTypeFormat isKindOf: GtLFileFormat).
	self
		assert: GtLExampleCopyAction jsonTypeFormat versionKey
		equals: GtLTypedRecord jsonTypeFormat versionKey.
	^ aRecord
]
