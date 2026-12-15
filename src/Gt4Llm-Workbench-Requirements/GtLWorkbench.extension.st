Extension { #name : 'GtLWorkbench' }

{ #category : '*Gt4Llm-Workbench-Requirements' }
GtLWorkbench >> gtRequirementsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Requirements coverage';
		id: #'workbench-requirements';
		priority: 60;
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuItemPreview: [ 'which requirements examples prove, name or only partly meet' ];
		action: [ :anElement | anElement phlow spawnObject: GtLRequirementCoverage current ]
]
