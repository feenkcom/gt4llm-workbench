"
I am the one place that says which packages are the workbench's, as its baseline BaselineOfGt4LlmWorkbench lists them.

- {{gtMethod:GtLWorkbenchPackages class>>#packageNames}}: the baseline's packages, less the example client package.
- {{gtMethod:GtLWorkbenchPackages class>>#agentImagePackageNames}}: what an agent image may load of the workbench: Gt4Llm-Host, Gt4Llm-Operations and Gt4Llm-Workbench-AgentImage, plus Gt4Llm-Operations-Beacon, an optional package ({{gtMethod:GtLWorkbenchPackages class>>#optionalAgentImagePackages}}) that the startup script loads only when the image has GT's Beacon classes. Never the packages only the workbench image runs (Gt4Llm-Operations-Images, Gt4Llm-Workbench, Gt4Llm-Workbench-Requirements) or an examples package.
- {{gtMethod:GtLWorkbenchPackages class>>#workbenchPackageNames}}: the packages that follow an agent image's code policy together, the baseline's and the former ones that a load of the workbench code empties.

I read the baseline by name ({{gtMethod:GtLWorkbenchPackages class>>#baseline}}), because an agent image may have the packages without it; there, asking me fails with a message that says so, and {{gtMethod:GtLWorkbenchPackages class>>#hasBaseline}} tells beforehand.
"
Class {
	#name : 'GtLWorkbenchPackages',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchPackages class >> agentImagePackageName [
	^ self package name asString
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> agentImagePackageNames [
	"What an agent image loads of the workbench: the agent-image package and the packages it requires in the baseline, transitively, plus the optional agent-image packages the baseline lists (optionalAgentImagePackages), in the baseline's order."

	| theSpecs theNeeded theNext |
	theSpecs := self baselinePackageSpecs.
	theNeeded := Set new.
	theNext := OrderedCollection with: self agentImagePackageName.
	theNext addAll: (self optionalAgentImagePackages collect: [ :each | each key ]).
	[ theNext isEmpty ]
		whileFalse: [ | aName |
			aName := theNext removeFirst.
			(theNeeded includes: aName)
				ifFalse: [ theNeeded add: aName.
					(theSpecs detect: [ :each | each name = aName ] ifNone: [ nil ])
						ifNotNil: [ :aSpec | theNext addAll: aSpec requires ] ] ].
	^ (theSpecs
		collect: [ :each | each name ]
		thenSelect: [ :each | theNeeded includes: each ]) asArray
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> baseline [
	"The workbench's baseline, looked up by name: agent images have the packages without it."

	^ Smalltalk globals
		at: self baselineName
		ifAbsent: [ self
				error: 'the workbench''s baseline ' , self baselineName
						, ' is not loaded: load the workbench with its baseline' ]
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> baselineName [
	^ #BaselineOfGt4LlmWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> baselinePackageSpecs [
	"The packages the baseline lists, in its order."

	^ self baseline project version packages
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> formerPackageNames [
	"The packages of earlier versions that a load of the workbench code empties: Gt4Llm-Workbench-Session became the agent-image package."

	^ #('Gt4Llm-Workbench-Session')
]

{ #category : 'testing' }
GtLWorkbenchPackages class >> hasBaseline [
	"Whether this image has the workbench's baseline: a workbench image loaded with it, and an agent image made from a copy of its installation; not an agent image that loaded only the agent-image packages."

	^ Smalltalk globals includesKey: self baselineName
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> optionalAgentImagePackages [
	"The agent-image packages an agent image loads only when it has the classes each needs, by package name; the startup script skips the others (GtLStartupScript>>#optionalPackagesSource). Operations-Beacon needs GT's Beacon: every class its class definitions name outside the workbench packages."

	^ {'Gt4Llm-Operations-Beacon'
			-> #(#BeaconSignal #FileLogger #GtBeaconSignalsEmitter #GtBeaconLogEvent #TGtBeaconSignalStartEndType)}
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> packageNames [
	"The packages of the baseline, in its order, less those of its group ExampleClient: an example client package is not a workbench package."

	| theExampleClientNames |
	theExampleClientNames := (self baseline project version groups
			detect: [ :each | each name = 'ExampleClient' ]
			ifNone: [ nil ]) ifNil: [ #() ] ifNotNil: [ :aGroup | aGroup includes ].
	^ (self baselinePackageSpecs
		collect: [ :each | each name ]
		thenReject: [ :each | theExampleClientNames includes: each ]) asArray
]

{ #category : 'accessing' }
GtLWorkbenchPackages class >> workbenchPackageNames [
	"The packages that follow the agent image code policy together: the baseline's and the former ones."

	^ self packageNames , self formerPackageNames
]
