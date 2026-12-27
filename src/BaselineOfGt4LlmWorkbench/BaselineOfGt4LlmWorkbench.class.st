"
I am the baseline of the Agent Workbench repository, gt4llm-workbench.

I list only this repository's packages: loading me into a GT that has gt4llm fetches neither GT nor gt4llm. My groups:
- Core: what a workbench image runs, from {{gtPackage:Gt4Llm-Host}} and {{gtPackage:Gt4Llm-Operations}} up to {{gtPackage:Gt4Llm-Workbench}}; it loads no example.
- ExampleClient: {{gtPackage:Gt4Llm-Workbench-ExampleClient}}, the client-shaped steps that examples put into an agent image.
- Examples: the examples of every package, each in its package `<package>-Examples`, with the fakes and fixtures they use.
- default: Core, the optional {{gtPackage:Gt4Llm-Workbench-Requirements}}, ExampleClient and Examples.

{{gtPackage:Gt4Llm-Workbench-AgentImage}}, with Host and Operations below it, is what an agent image loads of the workbench, plus Operations-Beacon when the image has GT's Beacon ({{gtMethod:GtLWorkbenchPackages class>>#agentImagePackageNames}}); it requires no other workbench package. I load my packages atomically, in one go, so that a class moved between them keeps its instances and subclasses. {{gtMethod:BaselineOfGt4LlmWorkbench class>>#loadLepiter}} registers this repository's Lepiter database.
"
Class {
	#name : 'BaselineOfGt4LlmWorkbench',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfGt4LlmWorkbench',
	#package : 'BaselineOfGt4LlmWorkbench'
}

{ #category : 'loading' }
BaselineOfGt4LlmWorkbench class >> loadLepiter [
	"Registers the Lepiter database of this repository's checkout. Unlike the loadLepiter of other baselines it neither reloads every database nor registers an absolute path: GtLWorkbenchLepiterRegistration adds only this database, relative to the image directory, and does nothing when it is there already. The baseline is loaded before the class exists."

	^ (Smalltalk at: #GtLWorkbenchLepiterRegistration) current register
]

{ #category : 'baselines' }
BaselineOfGt4LlmWorkbench >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec
				package: 'Gt4Llm-Host';
				package: 'Gt4Llm-Operations' with: [ spec requires: #('Gt4Llm-Host') ];
				package: 'Gt4Llm-Operations-Beacon'
					with: [ spec requires: #('Gt4Llm-Operations') ];
				package: 'Gt4Llm-Operations-Images'
					with: [ spec requires: #('Gt4Llm-Host' 'Gt4Llm-Operations') ];
				package: 'Gt4Llm-Workbench-AgentImage'
					with: [ spec requires: #('Gt4Llm-Host' 'Gt4Llm-Operations') ];
				package: 'Gt4Llm-Workbench'
					with: [ spec
							requires: #('Gt4Llm-Operations-Beacon' 'Gt4Llm-Operations-Images' 'Gt4Llm-Workbench-AgentImage') ];
				package: 'Gt4Llm-Workbench-Requirements'
					with: [ spec requires: #('Gt4Llm-Workbench') ];
				package: 'Gt4Llm-Workbench-ExampleClient'
					with: [ spec requires: #('Gt4Llm-Workbench-AgentImage') ];
				package: 'Gt4Llm-Host-Examples' with: [ spec requires: #('Gt4Llm-Host') ];
				package: 'Gt4Llm-Operations-Examples'
					with: [ spec requires: #('Gt4Llm-Operations' 'Gt4Llm-Host-Examples') ];
				package: 'Gt4Llm-Operations-Beacon-Examples'
					with: [ spec
							requires: #('Gt4Llm-Operations-Beacon' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples') ];
				package: 'Gt4Llm-Operations-Images-Examples'
					with: [ spec
							requires: #('Gt4Llm-Operations-Images' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples') ];
				package: 'Gt4Llm-Workbench-AgentImage-Examples'
					with: [ spec
							requires: #('Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples') ];
				package: 'Gt4Llm-Workbench-Examples'
					with: [ spec
							requires: #('Gt4Llm-Workbench' 'Gt4Llm-Workbench-ExampleClient' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Beacon-Examples' 'Gt4Llm-Workbench-AgentImage-Examples') ];
				package: 'Gt4Llm-Workbench-Requirements-Examples'
					with: [ spec requires: #('Gt4Llm-Workbench-Requirements' 'Gt4Llm-Workbench-Examples') ].
			spec
				group: 'Core'
					with: #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Beacon' 'Gt4Llm-Operations-Images' 'Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench');
				group: 'ExampleClient' with: #('Gt4Llm-Workbench-ExampleClient');
				group: 'Examples'
					with: #('Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Beacon-Examples' 'Gt4Llm-Operations-Images-Examples' 'Gt4Llm-Workbench-AgentImage-Examples' 'Gt4Llm-Workbench-Examples' 'Gt4Llm-Workbench-Requirements-Examples');
				group: 'default'
					with: #('Core' 'Gt4Llm-Workbench-Requirements' 'ExampleClient' 'Examples') ]
]

{ #category : 'accessing' }
BaselineOfGt4LlmWorkbench >> project [
	"Atomic: one load of all the packages, so a class that moves between them keeps its instances and subclasses, as BaselineOfSpec2 does."

	^ super project
		loadType: #atomic;
		yourself
]
