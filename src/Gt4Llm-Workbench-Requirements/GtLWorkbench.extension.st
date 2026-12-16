Extension { #name : 'GtLWorkbench' }

{ #category : '*Gt4Llm-Workbench-Requirements' }
GtLWorkbench >> gtRequirementsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Requirements coverage';
		id: #'workbench-requirements';
		priority: 60;
		menuItemGroup: (self class menuGroupNamed: #Inspection);
		action: [ :anElement | anElement phlow spawnObject: GtLRequirementCoverage current ]
]
