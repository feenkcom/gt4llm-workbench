"
I am the examples of the remote protocol: the sources the workbench image sends to an agent image, built by the class-side remote methods of the classes that answer them ({{gtClass:GtLRemoteSource}}).

{{gtMethod:GtLRemoteSourceExamples>>#everyRemoteSourceNamesOnlyWhatAnAgentImageHas}} builds every remote source with sample arguments, parses it, and checks that every global it names and every message it sends is in a package an agent image loads: GT's, gt4llm's or the workbench's agent-image packages, not Gt4Llm-Workbench or an example package, also not as an extension method there. Any implementor of a message counts; whether its receiver understands it is not checked, so a message sent to the wrong object of the agent image passes. A receiver text that the message would join is refused when the source is built ({{gtMethod:GtLRemoteSourceExamples>>#aReceiverTextThatTheMessageWouldJoinIsRefused}}).

{{gtMethod:GtLRemoteSourceExamples>>#everySourceTheWorkbenchImageSendsIsMadeByARemoteMethod}} checks the other side. Every source a production method gives an evaluation in an agent image (evaluate:, evaluate:in:, primitiveEvaluate:, label:source:, {{gtClass:GtLImageEvaluation}} workSession:source:) is followed back: through temporaries, into the methods that answer it, and from a parameter to every sender. It must come from a remote method or an envelope around one; a slot and an action's parameter are taken as given, and so is the text a person typed in the image playground. It is a guard for the shapes the code uses, not a proof: implementors and parameters are followed in two sets, and it does not see a source given through `perform:`, kept in a slot, passed as a parameter of a method that nothing sends, or a literal sent a message whose production implementors answer a slot, such as `value` ({{gtClass:GtLWrittenSourceShapes}}, {{gtMethod:GtLRemoteSourceExamples>>#theWriteCheckFollowsAHelperButNotPerformOrAParameterNoMethodPasses}}). The protocol remote is only on the class side of the classes an agent image has.
"
Class {
	#name : 'GtLRemoteSourceExamples',
	#superclass : 'Object',
	#instVars : [
		'alsoChecked'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Image',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLRemoteSourceExamples >> aReceiverTextThatTheMessageWouldJoinIsRefused [
	"A receiver text is a global, a variable or unary sends to one; a keyword or binary message would join the message sent to it, so it is refused, and goes as an expression instead."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a message the workbench image sends to an agent image is built from a literal selector and literal arguments'>
	| theRefusals |
	theRefusals := #('Smalltalk at: #GtLAgentImageStartup' '3 + 4')
			collect: [ :aText | 
				[ GtLRemoteSource
					to: aText
					send: #printString
					with: #().
				nil ] on: Error do: [ :anError | anError messageText ] ].
	self
		assert: theRefusals first
		equals: '''Smalltalk at: #GtLAgentImageStartup'' is no receiver text: a global, a variable or unary sends to one; give another receiver as an expression (GtLRemoteSource expression:)'.
	self assert: theRefusals second notNil.
	self
		assert: (GtLRemoteSource
				to: (GtLRemoteSource expression: 'Smalltalk at: #GtLAgentImageStartup')
				send: #printString
				with: #())
		equals: '(Smalltalk at: #GtLAgentImageStartup) printString'.
	^ theRefusals
]

{ #category : 'examples' }
GtLRemoteSourceExamples >> aRemoteSourcePrintsItsArgumentsAsLiterals [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a message the workbench image sends to an agent image is built from a literal selector and literal arguments'>
	| aSource |
	aSource := GtLRemoteSource
			to: 'GtLAcpSessionDriver current'
			send: #setConfigOption:value:of:
			with: {'model'.
					'it''s'.
					'run-1'}.
	self
		assert: aSource
		equals: 'GtLAcpSessionDriver current setConfigOption: ''model'' value: ''it''''s'' of: ''run-1'''.
	self
		assert: (GtLRemoteSource
				to: 'GtLAgentImageStartup current'
				send: #resumeRestoredProcesses
				with: #())
		equals: 'GtLAgentImageStartup current resumeRestoredProcesses'.
	self
		assert: ([ GtLRemoteSource
				to: 'x'
				send: #stop:
				with: #().
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: '#stop: takes 1 arguments'.
	^ aSource
]

{ #category : 'examples' }
GtLRemoteSourceExamples >> aValueThatIsNoLiteralIsPassedAsAnExpression [
	"A colour or a time is passed as the expression that makes it in the agent image; an expression is also a receiver. Any other object is refused with the reason."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a message the workbench image sends to an agent image is built from a literal selector and literal arguments'>
	| aColour aSource |
	aColour := GtLRemoteSource
			expression: (GtLRemoteSource
					to: 'Color'
					send: #fromHexString:
					with: #('E8F0FE')).
	aSource := GtLRemoteSource
			to: (GtLRemoteSource
					expression: (GtLRemoteSource
							to: 'GtLWorldMarking current'
							send: #title:tint:
							with: {'Parser fix'.
									aColour}))
			send: #markAll
			with: #().
	self
		assert: aSource
		equals: '(GtLWorldMarking current title: ''Parser fix'' tint: (Color fromHexString: ''E8F0FE'')) markAll'.
	self
		assert: (Smalltalk compiler evaluate: aColour text) asHexString
		equals: 'E8F0FE'.
	self
		assert: ([ GtLRemoteSource
				to: 'aMarking'
				send: #title:tint:
				with: {'Parser fix'.
						Color red}.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'Color red is no literal: an argument of a remote source is a literal, or the expression that makes the value in the agent image (GtLRemoteSource expression:)'.
	^ aSource
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> agentImageHasGlobalNamed: aName [
	"A class of a package an agent image loads, or another global (Smalltalk, Processor)."

	| aGlobal |
	aGlobal := Smalltalk globals at: aName asSymbol ifAbsent: [ ^ false ].
	^ aGlobal isClass not
		or: [ self isAgentImagePackageNamed: aGlobal package name ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> agentImageImplements: aSelector [
	^ (SystemNavigation default allImplementorsOf: aSelector)
		anySatisfy: [ :each | self isAgentImagePackageNamed: each package name ]
]

{ #category : 'initialization' }
GtLRemoteSourceExamples >> checkAlso: aClass [
	"The check counts the methods of aClass as production methods too, so an example shows on them what it catches."

	alsoChecked := {aClass}
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> envelopeSelectors [
	"The messages of the control channel's caller that wrap a remote source in the statements that answer its value (GtLWorkSessionImageController class>>#plainValueSourceOf:)."

	^ #(#plainValueSourceOf: #textSourceOf:)
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> evaluationSelectors [
	"The messages that send a source to an agent image, with the index of their source argument."

	^ Dictionary new
		at: #evaluate: put: 1;
		at: #evaluate:in: put: 1;
		at: #primitiveEvaluate: put: 1;
		at: #label:source: put: 2;
		at: #workSession:source: put: 2;
		yourself
]

{ #category : 'following' }
GtLRemoteSourceExamples >> evaluationsIn: aMethod [
	"The sends of aMethod that give a source to an agent image; an evaluation by a compiler (Smalltalk compiler, self class compiler) runs in this image."

	^ aMethod ast allChildren
		select: [ :aNode | 
			aNode isMessage
				and: [ (self evaluationSelectors includesKey: aNode selector)
						and: [ (aNode receiver isMessage and: [ aNode receiver selector = #compiler ]) not ] ] ]
]

{ #category : 'examples' }
GtLRemoteSourceExamples >> everyRemoteSourceNamesOnlyWhatAnAgentImageHas [
	"Every source of every remote method, for every value its senders give a selector parameter, parses as statements without a return, and every global it names and every message it sends is in a package an agent image loads: GT's, gt4llm's or one of the workbench's agent-image packages (GtLWorkbenchPackages class>>#agentImagePackageNames), never Gt4Llm-Workbench or an example package, also not as an extension method there. Any implementor of a message counts: whether the class of its receiver understands it is not checked."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 every source the workbench image sends to an agent image parses, and every global it names and every message it sends is in a package an agent image loads'>
	| theChecked |
	theChecked := self remoteMethods
			collect: [ :aMethod | 
				| theUnknown |
				theUnknown := (self sourcesOf: aMethod)
						flatCollect: [ :aSource | self namesNoAgentImageHasIn: aSource ].
				self
					assert: theUnknown isEmpty
					description: [ aMethod printString , ' names what no agent image has: '
							, (', ' join: theUnknown asSet asSortedCollection) ].
				aMethod ].
	self assert: theChecked size >= 24.
	^ theChecked
]

{ #category : 'examples' }
GtLRemoteSourceExamples >> everySourceTheWorkbenchImageSendsIsMadeByARemoteMethod [
	"Every source a production method gives an evaluation in an agent image (evaluationSelectors) is made by a remote method: no other method writes or joins one (writesASource:). Only the class sides of the agent-image packages have a protocol remote."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 every source the workbench image sends to an agent image is a class-side method of the class that answers it, in its protocol remote'>
	| theMethods theWritten theMisplaced |
	theMethods := self productionMethods.
	theWritten := theMethods select: [ :aMethod | self writesASource: aMethod ].
	self
		assert: theWritten isEmpty
		description: [ 'sources made outside a remote method: '
				, (', ' join: (theWritten collect: [ :each | each printString ])) ].
	theMisplaced := theMethods
			select: [ :aMethod | 
				aMethod protocolName = #remote
					and: [ aMethod methodClass isClassSide not
							or: [ (GtLWorkbenchPackages agentImagePackageNames includes: aMethod package name)
									not ] ] ].
	self
		assert: theMisplaced isEmpty
		description: [ 'remote methods outside the class sides of the agent-image packages: '
				, (', ' join: (theMisplaced collect: [ :each | each printString ])) ].
	^ theMethods size
]

{ #category : 'following' }
GtLRemoteSourceExamples >> implementorsOf: aSend in: aMethod [
	"The production methods a send may run: for a send to self or super, the method of aMethod's class or of a subclass; for self class, the same on the class side; else every production implementor."

	| aClass |
	aClass := (aSend receiver isSelfVariable or: [ aSend receiver isSuperVariable ])
			ifTrue: [ aMethod methodClass ]
			ifFalse: [ (aSend receiver isMessage
					and: [ aSend receiver selector = #class
							and: [ aSend receiver receiver isSelfVariable ] ])
					ifTrue: [ aMethod methodClass classSide ]
					ifFalse: [ nil ] ].
	aClass
		ifNil: [ ^ (SystemNavigation default allImplementorsOf: aSend selector)
				select: [ :each | self isProductionMethod: each ] ].
	^ ((aClass withAllSubclasses
		collect: [ :each | each lookupSelector: aSend selector ])
		reject: [ :each | each isNil ]) asSet
		select: [ :each | self isProductionMethod: each ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> isAgentImagePackageNamed: aName [
	"An agent image is a GT image with the agent-image packages of the workbench: it has every package but the other packages of the workbench's repository."

	^ (self isRepositoryPackageNamed: aName) not
		or: [ GtLWorkbenchPackages agentImagePackageNames includes: aName ]
]

{ #category : 'following' }
GtLRemoteSourceExamples >> isAnswerOfARemoteMethod: aSend in: aMethod implementors: theImplementors parameters: theParameters [
	"Whether the answer of aSend is made by a remote method: aSend is a remote method or an envelope around a source made by one, or every production method it may run returns only such sources. An abstract method (subclassResponsibility) leaves it to its overrides, which are implementors too."

	(self remoteSelectors includes: aSend selector) ifTrue: [ ^ true ].
	(self envelopeSelectors includes: aSend selector)
		ifTrue: [ ^ self
				isMadeByARemoteMethod: aSend arguments first
				in: aMethod
				implementors: theImplementors
				parameters: theParameters ].
	aSend selector = #subclassResponsibility ifTrue: [ ^ true ].
	^ (self implementorsOf: aSend in: aMethod)
		ifEmpty: [ false ]
		ifNotEmpty: [ :theMethods | 
			theMethods
				allSatisfy: [ :anImplementor | 
					(theImplementors includes: anImplementor)
						or: [ theImplementors add: anImplementor.
							(anImplementor ast allChildren select: [ :each | each isReturn ])
								ifEmpty: [ false ]
								ifNotEmpty: [ :theReturns | 
									theReturns
										allSatisfy: [ :aReturn | 
											self
												isMadeByARemoteMethod: aReturn value
												in: anImplementor
												implementors: theImplementors
												parameters: theParameters ] ] ] ] ]
]

{ #category : 'following' }
GtLRemoteSourceExamples >> isGivenARemoteSource: aParameterName by: aMethod implementors: theImplementors parameters: theParameters [
	"Whether every production sender of aMethod passes, as its parameter aParameterName, a source made by a remote method. A method without production senders passes: the check does not see who would call it."

	| aKey anIndex |
	(self evaluationSelectors includesKey: aMethod selector) ifTrue: [ ^ true ].
	aKey := aMethod -> aParameterName.
	(theParameters includes: aKey) ifTrue: [ ^ true ].
	theParameters add: aKey.
	anIndex := aMethod argumentNames indexOf: aParameterName.
	^ ((SystemNavigation default allSendersOf: aMethod selector)
		select: [ :each | self isProductionMethod: each ])
		allSatisfy: [ :aSender | 
			(aSender ast allChildren
				select: [ :each | each isMessage and: [ each selector = aMethod selector ] ])
				allSatisfy: [ :aSend | 
					self
						isMadeByARemoteMethod: (aSend arguments at: anIndex)
						in: aSender
						implementors: theImplementors
						parameters: theParameters ] ]
]

{ #category : 'following' }
GtLRemoteSourceExamples >> isMadeByARemoteMethod: aNode in: aMethod implementors: theImplementors parameters: theParameters [
	"Whether the value of aNode, a source in aMethod, is made by a remote method (see the class comment). The two sets hold what is being followed, which counts as made by a remote method meanwhile, so that a cycle ends: theImplementors the methods whose returns are followed (isAnswerOfARemoteMethod:in:implementors:parameters:), theParameters the pairs method -> parameter name whose senders are followed (isGivenARemoteSource:by:implementors:parameters:). They are kept apart: a helper followed for its returns is not yet checked for what its senders pass it."

	(self methodsThatSendTheSourceOfAPerson includes: aMethod) ifTrue: [ ^ true ].
	aNode isLiteralNode ifTrue: [ ^ aNode value isNil ].
	aNode isMessage
		ifTrue: [ ^ self
				isAnswerOfARemoteMethod: aNode
				in: aMethod
				implementors: theImplementors
				parameters: theParameters ].
	aNode isVariable ifFalse: [ ^ false ].
	(aMethod argumentNames includes: aNode name)
		ifTrue: [ ^ self
				isGivenARemoteSource: aNode name
				by: aMethod
				implementors: theImplementors
				parameters: theParameters ].
	(aMethod methodClass allInstVarNames includes: aNode name) ifTrue: [ ^ true ].
	^ (aMethod ast allChildren
		select: [ :each | each isAssignment and: [ each variable name = aNode name ] ])
		ifEmpty: [ false ]
		ifNotEmpty: [ :theAssignments | 
			theAssignments
				allSatisfy: [ :each | 
					self
						isMadeByARemoteMethod: each value
						in: aMethod
						implementors: theImplementors
						parameters: theParameters ] ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> isProductionMethod: aMethod [
	"A method of the repository's packages but its examples, or of a class the check is shown on (checkAlso:)."

	| aName |
	(alsoChecked notNil
		and: [ alsoChecked includes: aMethod methodClass instanceSide ])
		ifTrue: [ ^ true ].
	aName := aMethod package name.
	^ (self isRepositoryPackageNamed: aName)
		and: [ (aName endsWith: '-Examples') not ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> isRepositoryPackageNamed: aName [
	^ (aName beginsWith: 'Gt4Llm-Workbench')
		or: [ (aName beginsWith: 'Gt4Llm-Host')
				or: [ aName beginsWith: 'Gt4Llm-Operations' ] ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> methodsThatSendTheSourceOfAPerson [
	"The methods that give an evaluation the text a person typed: the Do it of the image playground."

	^ {GtLImagePlayground >> #doItFrom:}
]

{ #category : 'following' }
GtLRemoteSourceExamples >> namesNoAgentImageHasIn: aSource [
	"The globals aSource names and the selectors it sends that no agent image has. aSource must parse as statements without a return."

	| aTree |
	aTree := (RBParser parseExpression: aSource) doSemanticAnalysis.
	self
		assert: (aTree allChildren noneSatisfy: [ :each | each isReturn ])
		description: [ 'the source returns: ' , aSource ].
	^ (aTree allChildren
		select: [ :each | 
			(each isVariable
				and: [ each variable isLiteralVariable
						and: [ (self agentImageHasGlobalNamed: each name) not ] ])
				or: [ each isMessage and: [ (self agentImageImplements: each selector) not ] ] ])
		collect: [ :each | each isVariable ifTrue: [ each name ] ifFalse: [ '#' , each selector ] ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> productionMethods [
	"The methods of the workbench repository's packages, without its examples."

	^ (PackageOrganizer default packages
		select: [ :aPackage | 
			(self isRepositoryPackageNamed: aPackage name)
				and: [ (aPackage name endsWith: '-Examples') not ] ])
		flatCollect: [ :aPackage | aPackage methods ]
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> remoteMethods [
	"The class-side methods in the protocol remote of the agent-image packages."

	^ (GtLWorkbenchPackages agentImagePackageNames
		flatCollect: [ :aName | 
			(PackageOrganizer default packageNamed: aName) definedClasses
				flatCollect: [ :aClass | aClass class methods select: [ :each | each protocolName = #remote ] ] ])
		asArray
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> remoteSelectors [
	^ (self remoteMethods collect: [ :each | each selector ]) asSet
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> sampleArgumentsFor: aKeyword [
	"The values a remote method is asked with, by the keyword of the parameter: every selector its senders pass, a colour, no time or a time, a number of seconds or milliseconds, both booleans, class names, else a name."

	aKeyword = 'markingSource:' ifTrue: [ ^ #(#markAll #closeAll #openOneWorld) ].
	aKeyword = 'answering:' ifTrue: [ ^ #(#summaryString #toolMessage) ].
	aKeyword = 'tint:' ifTrue: [ ^ {Color red} ].
	(#('from:' 'to:') includes: aKeyword)
		ifTrue: [ ^ {nil.
				DateAndTime fromString: '2026-12-28T10:00:00Z'} ].
	(#('openToolsInMarkedWorldWithinSource:' 'quitSourceAfterMilliseconds:' 'saveAndQuitSourceAfterMilliseconds:')
		includes: aKeyword) ifTrue: [ ^ #(30) ].
	aKeyword = 'rewriteAgentConfigurationDryRunSource:' ifTrue: [ ^ #(true false) ].
	aKeyword = 'hasClassesNamedSource:'
		ifTrue: [ ^ #(#(#GtLACPClaudeCodeClient #GtLACPSessionRegistry)) ].
	^ #('run-1')
]

{ #category : 'accessing' }
GtLRemoteSourceExamples >> sourcesOf: aRemoteMethod [
	"The sources aRemoteMethod answers, one for each combination of the sample values of its parameters (sampleArgumentsFor:). A remote method that cannot take the sample values of a keyword needs its own values in sampleArgumentsFor:."

	| theCombinations |
	theCombinations := aRemoteMethod selector keywords
			inject: #(#())
			into: [ :theSoFar :aKeyword | 
				theSoFar
					flatCollect: [ :theArguments | 
						(self sampleArgumentsFor: aKeyword)
							collect: [ :aValue | theArguments copyWith: aValue ] ] ].
	aRemoteMethod numArgs = 0 ifTrue: [ theCombinations := #(#()) ].
	^ theCombinations
		collect: [ :theArguments | 
			[ aRemoteMethod methodClass instanceSide
				perform: aRemoteMethod selector
				withArguments: theArguments asArray ]
				on: Error
				do: [ :anError | 
					self
						assert: false
						description: [ aRemoteMethod printString , ' fails on the sample arguments '
								, theArguments printString , ' (' , anError description
								, '): give its keywords their own values in sampleArgumentsFor:' ] ] ]
]

{ #category : 'examples' }
GtLRemoteSourceExamples >> theWriteCheckFollowsAHelperButNotPerformOrAParameterNoMethodPasses [
	"The check of written sources is a guard for the shapes the code uses, not a proof (GtLWrittenSourceShapes). It follows a source through a helper that answers its argument, back to the literal its sender passes. It does not see a source sent with perform:, given to a parameter that no production method passes, or a literal sent a message whose production implementors answer a slot (value, an association's value); a slot is taken as given."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 every source the workbench image sends to an agent image is a class-side method of the class that answers it, in its protocol remote'>
	| aChecker theWriters |
	aChecker := self class new checkAlso: GtLWrittenSourceShapes.
	theWriters := (GtLWrittenSourceShapes methods
			select: [ :aMethod | aChecker writesASource: aMethod ])
			collect: [ :aMethod | aMethod selector ].
	self assert: theWriters asArray equals: #(#evaluateThroughAHelperOn:).
	^ theWriters
]

{ #category : 'following' }
GtLRemoteSourceExamples >> writesASource: aMethod [
	"Whether aMethod gives an evaluation in an agent image a source that no remote method made."

	^ (self evaluationsIn: aMethod)
		anySatisfy: [ :aSend | 
			(self
				isMadeByARemoteMethod: (aSend arguments
						at: (self evaluationSelectors at: aSend selector))
				in: aMethod
				implementors: Set new
				parameters: Set new) not ]
]
