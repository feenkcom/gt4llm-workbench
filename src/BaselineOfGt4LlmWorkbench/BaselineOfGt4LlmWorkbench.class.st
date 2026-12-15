"
I am the baseline of the Agent Workbench repository, gt4llm-workbench. I list only its own packages, so loading me into a GT that has gt4llm fetches neither GT nor gt4llm: Core is what a manager image runs, default adds the optional requirements layer. I load my packages atomically, in one go, so that a class moved between them keeps its instances and subclasses.
"
Class {
	#name : 'BaselineOfGt4LlmWorkbench',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfGt4LlmWorkbench',
	#package : 'BaselineOfGt4LlmWorkbench'
}

{ #category : 'baselines' }
BaselineOfGt4LlmWorkbench >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec
				package: 'Gt4Llm-Workbench-Session';
				package: 'Gt4Llm-Workbench'
					with: [ spec requires: #('Gt4Llm-Workbench-Session') ];
				package: 'Gt4Llm-Workbench-Requirements'
					with: [ spec requires: #('Gt4Llm-Workbench') ].
			spec
				group: 'Core' with: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench');
				group: 'default' with: #('Core' 'Gt4Llm-Workbench-Requirements') ]
]

{ #category : 'accessing' }
BaselineOfGt4LlmWorkbench >> project [
	"Atomic: one load of all the packages, so a class that moves between them keeps its instances and subclasses, as BaselineOfSpec2 does."

	^ super project
		loadType: #atomic;
		yourself
]
