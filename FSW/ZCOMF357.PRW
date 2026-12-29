#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'
//#Include 'MATA094.ch'
//#Include "GCTXDEF.CH"

//STATIC cOperID	 := "000"	  // Variavel para armazenar a operação que foi executada
STATIC oModelCT	 := NIL
STATIC aCamposC7 := {}
STATIC aCamposDBL:= {}
STATIC cFieldSC7 := ''
STATIC lLGPD	 := FindFunction("SuprLGPD") .And. SuprLGPD()
Static aItensMark:= {}

#DEFINE OP_LIB	"001" // Liberado
#DEFINE OP_EST	"002" // Estornar
#DEFINE OP_SUP	"003" // Superior
#DEFINE OP_TRA	"004" // Transferir Superior
#DEFINE OP_REJ	"005" // Rejeitado
#DEFINE OP_BLQ	"006" // Bloqueio
#DEFINE OP_VIW	"007" // Visualizacao

/* Histórico de Merge com fonte padrão MATA094.PRW
	Data do fonte: 03/07/2026 17:51:30
	Atenção: Atualizar somente a data acima após realizar o merge. Não alterar as instruções abaixo.
	Pontos importantes:
		- Rotina customizada para que seja possível aprovar/rejeitar item a item quando Solicitação de Compra ou Item de Medição;
		- Os STRs (strings do ch) foram convertidos para string para não precisar do include;
		- Grande parte das diferenças no merge são de STRs convertidas, podendo ser ignoradas (desde que com atenção);
		- As funções customizadas criadas DEVEM sempre ficar no fim do arquivo, visando não atrapalhar futuros merges;
		- Functions foram transformadas em static function. Caso isso atrapalhe alguma execução, trocar a primeira letra para que
			a function do fonte MATA094.PRW seja executada. Exemplo: Function A094DOCNF para Static Function XA094DOCNF.
	Por: Rafael Riego
*/

//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef()
Definicao do Menu
@author Leonardo Quintania
@since 28/01/2013
@version 1.0
@return aRotina (vetor com botoes da EnchoiceBar)
/*/
//-------------------------------------------------------------------
Static Function MenuDef()

Local aRotina := {} //Array utilizado para controlar opcao selecionada
//Local aAcoes := {}
Local aOpcVIs	:= {}
Local aOpcSup	:= {}

ADD OPTION aOpcVis Title "Formulário da aprovação"	Action 'A94Visual' 			OPERATION 2 ACCESS 0 ID OP_VIW	//"Formulário da aprovação"
ADD OPTION aOpcVis Title "Documento emitido"		Action 'A097Visual(,,2)'	OPERATION 2 ACCESS 0     		//"Documento emitido"
ADD OPTION aOpcVis Title "Saldo para aprovação"		Action 'A097Consulta'		OPERATION 2 ACCESS 0     		//"Saldo para aprovação"

ADD OPTION aOpcSup Title "Aprovar pelo superior"	Action 'A94ExSuper'			OPERATION 4 ACCESS 0 ID OP_SUP	//"Aprovar pelo superior"
ADD OPTION aOpcSup Title "Transferir para superior"	Action 'A94ExTrans'			OPERATION 4 ACCESS 0 ID OP_TRA	//"Transferir para superior"

ADD OPTION aRotina Title "Pesquisar" 				Action 'PesqBrw'			OPERATION 1 ACCESS 0 			//"Pesquisar"
ADD OPTION aRotina Title "Aprovar"					Action 'A94ExLiber'			OPERATION 4 ACCESS 0 ID OP_LIB	//"Aprovar"
ADD OPTION aRotina Title "Rejeitar"					Action 'A094Rejeita'		OPERATION 4 ACCESS 0 ID OP_REJ 	//"Rejeitar"
ADD OPTION aRotina Title "Visualizar"				Action  aOpcVis				OPERATION 2 ACCESS 0 			//"Visualizar"
ADD OPTION aRotina Title "Bloquear"					Action 'A094Bloqu'			OPERATION 4 ACCESS 0 ID OP_BLQ	//"Bloquear"
ADD OPTION aRotina Title "Estornar"					Action 'A094VldEst'			OPERATION 5 ACCESS 0 ID OP_EST	//"Estornar"
ADD OPTION aRotina Title "Pendências de subordinados" Action 'A097Ausente'		OPERATION 3 ACCESS 0   
   		//"Pendências de subordinados"
ADD OPTION aRotina Title "Superior"					Action  aOpcSup				OPERATION 4 ACCESS 0 			//"Superior"

//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Ponto de entrada utilizado para inserir novas opcoes no array aRotina  ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
/*If ExistBlock("MTA094RO")
	If ValType(aAcoes := ExecBlock( "MTA094RO", .F., .F., {aRotina}) ) == "A"
		aRotina:= aAcoes
	EndIf
EndIf*/

Return aRotina

//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Definição do modelo de Dados

@author leonardo.quintania

@since 27/08/2013
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	Local oModel := Nil
	Local oStr1 := FWFormStruct(1,'SCR',{|cCampo| AllTrim(cCampo) $ "CR_FILIAL|CR_TIPO|CR_NUM|CR_TOTAL|CR_EMISSAO|CR_DATALIB|CR_OBS|CR_GRUPO|CR_ITGRP|CR_APROV|CR_STATUS"})
	Local oStr2 := FWFormStruct(1,'DBL',{|cCampo| !AllTrim(cCampo) $ "DBL_GRUPO|DBL_ITEM"})
	Local oStr3 := FWFormStruct(1,'SAK',{|cCampo| AllTrim(cCampo) $ "AK_NOME|AK_LIMITE|AK_TIPO"})
	Local oStr4 := NIL

	Local lCopy			:= .F.
	Local bLoad			:= nil
	Local oStrDBM := FWFormStruct(1,'DBM')
	Local lAlcSolCtb := SuperGetMv("MV_APRSCEC",.F.,.F.)
	Local cMT094CPC  := ""
	Local cCampoPC   := ""
	Local cMT094CCR  := ""
	Local aMT094CCR	:= {}
	Local nI			:= 0
	Local aFieldAgro	:= {} // Documentos do modulo Agro
	Local cMoedaAtual := ""
	Local cMoedaDoc 	:= ""
	Local aFiltroSC7  := {}
	Local cCpoAddC3		:= SuperGetMv("MV_C094C3",.F.,"")
	Local cC7JustFi		:= iif( SC7->(fieldPos("C7_JUSTIFI")) > 0, "C7_JUSTIFI|", "" )
	Local cDescCli 		:= ""
	Local cTamSx3		:= ""

	cFieldSC7 := ""

	aCamposC7  := MTGETFEC("SC7","C7")
	aCamposDBL := MTGETFEC("DBL","DBL")
	Aeval(aCamposC7,{|a| cFieldSC7+='|'+a}) //campos da estrutura do model

	If ExistBlock("MT094CPC")
		cCampoPC := ExecBlock( "MT094CPC", .f., .f.)
		cMT094CPC +=  IIF(VALTYPE(cCampoPC) == 'C',cCampoPC,'')
	Endif

	If SCR->CR_TIPO $ 'PC|AE'
		bLoad := {|oModel, lCopy | loadGridIt(oModel, lCopy, cMT094CPC)} //-- Bloco de carga de dados para PC e AE
	EndIf

	If SCR->CR_TIPO $ 'PV|DV' .And. FindFunction('FatItGrid') //-- Bloco de carga de dados para PV e DV
		bLoad := {|oModel | FatItGrid(oModel)}
	EndIf

	If ExistBlock("MT094CCR")
		cCampoPC := ExecBlock( "MT094CCR", .f., .f.)
		cMT094CCR +=  IIF(VALTYPE(cCampoPC) == 'C',cCampoPC,'')
	Endif

	If SCR->CR_TIPO $ 'IP|PC|AE'
		oStr4:= FWFormStruct(1,'SC7',{|cCampo| AllTrim(cCampo) $ "C7_ITEM|C7_PRODUTO|C7_DESCRI|C7_UM|C7_SEGUM|C7_QUANT|C7_PRECO|C7_TOTAL|C7_QTSEGUM|C7_VALFRE|C7_DESPESA|C7_SEGURO|C7_VALEMB|C7_VALIPI|C7_ICMSRET|C7_CODITE|C7_CODGRP|" + cC7JustFi + cFieldSC7})
		oStr4:RemoveField( 'C7_DESC' )
	ElseIf SCR->CR_TIPO == 'SA'
		oStr4:= FWFormStruct(1,'SCP',{|cCampo| AllTrim(cCampo) $ "CP_ITEM|CP_PRODUTO|CP_DESCRI|CP_UM|CP_SEGUM|CP_QUANT|CP_QTSEGUM"})
	ElseIf SCR->CR_TIPO == 'SC'
		oStr4:= FWFormStruct(1,'SC1',{|cCampo| AllTrim(cCampo) $ "C1_ITEM|C1_PRODUTO|C1_DESCRI|C1_UM|C1_SEGUM|C1_QUANT|C1_QTSEGUM"})
	ElseIf SCR->CR_TIPO $ 'IC|IR'
		oStr4:= FWFormStruct(1,'CNB',{|cCampo| AllTrim(cCampo) $ "CNB_ITEM|CNB_PRODUT|CNB_DESCRI|CNB_QUANT|CNB_VLUNIT|CNB_VLTOT|CNB_CC|CNB_CONTA|CNB_ITEMCT|CNB_CLVL"})
	ElseIf SCR->CR_TIPO $ 'IM|MD'
		oStr4:= FWFormStruct(1,'CNE',{|cCampo| AllTrim(cCampo) $ "CNE_ITEM|CNE_PRODUT|CNE_QUANT|CNE_VLUNIT|CNE_VLTOT|CNE_CC|CNE_CONTA|CNE_ITEMCT|CNE_CLVL"})
	ElseIf SCR->CR_TIPO $ 'NF'
		oStr4:= FWFormStruct(1,'SD1',{|cCampo| AllTrim(cCampo) $ "D1_ITEM|D1_COD|D1_QUANT|D1_VUNIT|D1_PEDIDO|D1_ITEMPC"})
	Elseif SCR->CR_TIPO == "CP" //Contrato Parceria
		oStr4:= FWFormStruct(1,'SC3',{|cCampo| AllTrim(cCampo) $ "C3_ITEM|C3_PRODUTO|C3_UM|C3_SEGUM|C3_QUANT|C3_QTSEGUM" + Iif(!Empty(cCpoAddC3),"|"+ cCpoAddC3,"") })
	Elseif SCR->CR_TIPO $ 'PV|DV'
		oStr4:= FWFormStruct(1,'SC6',{|cCampo| AllTrim(cCampo) $ "C6_ITEM|C6_PRODUTO|C6_DESCRI|C6_UM|C6_SEGUM|C6_QTDVEN|C6_UNSVEN|C6_PRCVEN|C6_VALOR|C6_DESCONT|C6_VALDESC"})
	EndIf



	If !(SCR->CR_TIPO $ 'SC|SA|CT|RV|MD|A1|A2|PV|DV')
		//-- Campo fornecedor para tipos diferentes de SA e SC
		oStr1:AddField("Provedor"														,;	// 	[01]  C   Titulo do campo
						"Provedor"														,;	// 	[02]  C   ToolTip do campo
						"CR_FORNECE"													,;	// 	[03]  C   Id do Field
						"C"																,;	// 	[04]  C   Tipo do campo
						TAMSX3("A2_NOME")[1]											,;	// 	[05]  N   Tamanho do campo
						0																,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						NIL																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.																)	// 	[14]  L   Indica se o campo é virtual
	EndIf

	If SCR->CR_TIPO $ 'PV|DV' //-- Cliente para Pedido de Vendas - Faturamento

		SC5->(dbSetOrder(1))
		If SC5->(MsSeek(FwxFilial("SC5")+AllTrim(SCR->CR_NUM)))
			If !(SC5->C5_TIPO $ "D")
				cDescCli := "Cliente" //Cliente
				cTamSx3  := FWSX3Util():GetFieldStruct( "A1_NOME" )[3]
			Else
				cDescCli := "Fornecedor" //Fornecedor
				cTamSx3  := FWSX3Util():GetFieldStruct( "A2_NOME" )[3]
			EndIf
		EndIf

		oStr1:AddField(cDescCli															,;	// 	[01]  C   Titulo do campo
						cDescCli														,;	// 	[02]  C   ToolTip do campo
						"CR_FORNECE"													,;	// 	[03]  C   Id do Field
						"C"																,;	// 	[04]  C   Tipo do campo
						cTamSx3															,;	// 	[05]  N   Tamanho do campo
						0																,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						NIL																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.																)	// 	[14]  L   Indica se o campo é virtual
	EndIf

	cMoedaAtual := SuperGetMv("MV_MOEDA"+AllTrim(Str(GetAdvFval("SAK", "AK_MOEDA", xFilial("SAK")+SCR->CR_APROV, 1),2)),.F.,"2")
	cMoedaDoc 	:= SuperGetMV("MV_MOEDA"+AllTrim(Str(GetAdvFval("SCR", "CR_MOEDA", xFilial("SCR")+SCR->CR_TIPO+SCR->CR_NUM, 1),2)),.F.,"2")

	//Campo de Moeda na primeira área da págin, onde mostra as informações da alçada
	oStr1:AddField( 	 "Moeda"															,;	// 	[01]  C   Titulo do campo
						"Moeda"															,;	// 	[02]  C   ToolTip do campo
						"CR_DMOEDA"														,;	// 	[03]  C   Id do Field
						"C"																,;	// 	[04]  C   Tipo do campo
						10																,;	// 	[05]  N   Tamanho do campo
						0																,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						{||.F.}															,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						{|| cMoedaDoc}													,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.T.																)	// 	[14]  L   Indica se o campo é virtual
	// Campo de Total Virtual para não ocorrer alteração quando a moeda não a primeira
	If !(SCR->CR_TIPO $ 'CT')
		oStr1:RemoveField('CR_TOTAL')

		oStr1:AddField(  "Valor Total"														,;	// 	[01]  C   Titulo do campo
						 "Valor Total"														,;	// 	[02]  C   ToolTip do campo
						 "CR_DTOTAL"														,;	// 	[03]  C   Id do Field
						 TamSX3("CR_TOTAL")[3]												,;	// 	[04]  C   Tipo do campo
						 TamSX3("CR_TOTAL")[1]												,;	// 	[05]  N   Tamanho do campo
						 TamSX3("CR_TOTAL")[2]												,;	// 	[06]  N   Decimal do campo
						 NIL																,;	// 	[07]  B   Code-block de validação do campo
						 {||.F.}															,;	// 	[08]  B   Code-block de validação When do campo
						 NIL																,;	//	[09]  A   Lista de valores permitido do campo
						 .F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						 NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						 NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						 NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						 .T.																)	// 	[14]  L   Indica se o campo é virtual
	Endif

	If SCR->CR_TIPO == "NF"
		oStr1:AddField("Divergência"													,;
						"Divergência"													,;	// 	[02]  C   ToolTip do campo
						"CR_TPBLOQ"														,;	// 	[03]  C   Id do Field
						"C"																,;	// 	[04]  C   Tipo do campo
						10																,;	// 	[05]  N   Tamanho do campo
						0																,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						NIL																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.																)	// 	[14]  L   Indica se o campo é virtual
	EndIf

	If !Empty(cMT094CCR)
		aMT094CCR := Separa(cMT094CCR,"|")
		For nI := 1 To Len(aMT094CCR)
			If !Empty(aMT094CCR[nI])
				oStr1:AddField(RetTitle(aMT094CCR[nI])											,;
					RetTitle(aMT094CCR[nI])											,;	// 	[02]  C   ToolTip do campo
				aMT094CCR[nI]													,;	// 	[03]  C   Id do Field
				TamSx3(aMT094CCR[nI])[3]										,;	// 	[04]  C   Tipo do campo
				TamSx3(aMT094CCR[nI])[1]										,;	// 	[05]  N   Tamanho do campo
				TamSx3(aMT094CCR[nI])[2]										,;	// 	[06]  N   Decimal do campo
				NIL																,;	// 	[07]  B   Code-block de validação do campo
				NIL																,;	// 	[08]  B   Code-block de validação When do campo
				NIL																,;	//	[09]  A   Lista de valores permitido do campo
				.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
				NIL																,;	//	[11]  B   Code-block de inicializacao do campo
				NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
				NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
				.F.																)	// 	[14]  L   Indica se o campo é virtual
			Endif
		Next nI
	Endif

	If !Empty(cMT094CPC) .And. SCR->CR_TIPO $ "PC|IP|AE"
		aMT094CPC := Separa(cMT094CPC,"|")
		For nI := 1 To Len(aMT094CPC)
			If !Empty(aMT094CPC[nI]) .And. Upper(SubStr(aMT094CPC[nI], 1, 2)) == "C7"
				oStr4:AddField(RetTitle(aMT094CPC[nI])											,;
					RetTitle(aMT094CPC[nI])											,;	// 	[02]  C   ToolTip do campo
				aMT094CPC[nI]													,;	// 	[03]  C   Id do Field
				TamSx3(aMT094CPC[nI])[3]										,;	// 	[04]  C   Tipo do campo
				TamSx3(aMT094CPC[nI])[1]										,;	// 	[05]  N   Tamanho do campo
				TamSx3(aMT094CPC[nI])[2]										,;	// 	[06]  N   Decimal do campo
				NIL																,;	// 	[07]  B   Code-block de validação do campo
				NIL																,;	// 	[08]  B   Code-block de validação When do campo
				NIL																,;	//	[09]  A   Lista de valores permitido do campo
				.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
				NIL																,;	//	[11]  B   Code-block de inicializacao do campo
				NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
				NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
				Iif(GetSx3Cache(aMT094CPC[nI], "X3_CONTEXT")=="V",.T.,.F.)			)	// 	[14]  L   Indica se o campo é virtual
			Endif
		Next nI
	Endif

	If SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9"  // Documentos do modulo Agro

		If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
			If OGXUtlOrig() .AND. FindFunction("OGX701AALC")
				//Retorna um array com os dado para adicionar no oStruct
				aFieldAgro := AGRXCOM4( SCR->CR_NUM, SCR->CR_TIPO, SCR->(RECNO()) )

				For nI := 1 To Len(aFieldAgro)
					oStr1:AddField(aFieldAgro[nI][1]											,;	// 	[01]  C   Titulo do campo
					aFieldAgro[nI][2]											,;	// 	[02]  C   ToolTip do campo
					aFieldAgro[nI][3]											,;	// 	[03]  C   Id do Field
					aFieldAgro[nI][4]											,;	// 	[04]  C   Tipo do campo
					aFieldAgro[nI][5]											,;	// 	[05]  N   Tamanho do campo
					aFieldAgro[nI][6]											,;	// 	[06]  N   Decimal do campo
					aFieldAgro[nI][7]											,;	// 	[07]  B   Code-block de validação do campo
					aFieldAgro[nI][8]											,;	// 	[08]  B   Code-block de validação When do campo
					aFieldAgro[nI][9]											,;	//	[09]  A   Lista de valores permitido do campo
					aFieldAgro[nI][10]											,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
					aFieldAgro[nI][11]											,;	//	[11]  B   Code-block de inicializacao do campo
					aFieldAgro[nI][12]											,;	//	[12]  L   Indica se trata-se de um campo chave
					aFieldAgro[nI][13]											,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
					aFieldAgro[nI][14]											)   // 	[14]  L   Indica se o campo é virtual
				Next nI
			EndIf
		EndIf

	EndIf

	//-- Campo Saldo na Data
	oStr3:AddField("Saldo na Data"													,;	// 	[01]  C   Titulo do campo
					"Saldo na Data"													,;	// 	[02]  C   ToolTip do campo
					"AK_SLDDATE"													,;	// 	[03]  C   Id do Field
					"N"																,;	// 	[04]  C   Tipo do campo
					TAMSX3("AK_LIMITE")[1]											,;	// 	[05]  N   Tamanho do campo
					0																,;	// 	[06]  N   Decimal do campo
					NIL																,;	// 	[07]  B   Code-block de validação do campo
					NIL																,;	// 	[08]  B   Code-block de validação When do campo
					NIL																,;	//	[09]  A   Lista de valores permitido do campo
					.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
					NIL																,;	//	[11]  B   Code-block de inicializacao do campo
					NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
					NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.																				)	// 	[14]  L   Indica se o campo é virtual

	//-- Campo Saldo Após a Liberação
	oStr3:AddField("Saldo Após Lib."															,;	// 	[01]  C   Titulo do campo
					"Saldo Após Lib."															,;	// 	[02]  C   ToolTip do campo
					"AK_SLDCALC"														,;	// 	[03]  C   Id do Field
					"N"																,;	// 	[04]  C   Tipo do campo
					TAMSX3("AK_LIMITE")[1]											,;	// 	[05]  N   Tamanho do campo
					0																	,;	// 	[06]  N   Decimal do campo
					NIL																,;	// 	[07]  B   Code-block de validação do campo
					NIL																,;	// 	[08]  B   Code-block de validação When do campo
					NIL																,;	//	[09]  A   Lista de valores permitido do campo
					.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
					NIL																,;	//	[11]  B   Code-block de inicializacao do campo
					NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
					NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
					.F.																)	// 	[14]  L   Indica se o campo é virtual

	oStr3:AddField(  RetTitle("DHL_LIMMIN")																,;	// 	[01]  C   Titulo do campo
					RetTitle("DHL_LIMMIN")																,;	// 	[02]  C   ToolTip do campo
					"DHL_LIMMIN"														,;	// 	[03]  C   Id do Field
					TAMSX3("DHL_LIMMIN")[3]																,;	// 	[04]  C   Tipo do campo
					TAMSX3("DHL_LIMMIN")[1]											,;	// 	[05]  N   Tamanho do campo
					TAMSX3("DHL_LIMMIN")[2]																	,;	// 	[06]  N   Decimal do campo
					NIL																,;	// 	[07]  B   Code-block de validação do campo
					NIL																,;	// 	[08]  B   Code-block de validação When do campo
					NIL																,;	//	[09]  A   Lista de valores permitido do campo
					.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
					NIL																,;	//	[11]  B   Code-block de inicializacao do campo
					NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
					.T.																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
					.T.																)	// 	[14]  L   Indica se o campo é virtual

	oStr3:AddField(  RetTitle("DHL_LIMMAX")																,;	// 	[01]  C   Titulo do campo
	RetTitle("DHL_LIMMAX")																,;	// 	[02]  C   ToolTip do campo
	"DHL_LIMMAX"														,;	// 	[03]  C   Id do Field
	TAMSX3("DHL_LIMMAX")[3]																,;	// 	[04]  C   Tipo do campo
	TAMSX3("DHL_LIMMAX")[1]											,;	// 	[05]  N   Tamanho do campo
	TAMSX3("DHL_LIMMAX")[2]																	,;	// 	[06]  N   Decimal do campo
	NIL																,;	// 	[07]  B   Code-block de validação do campo
	NIL																,;	// 	[08]  B   Code-block de validação When do campo
	NIL																,;	//	[09]  A   Lista de valores permitido do campo
	.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
	NIL																,;	//	[11]  B   Code-block de inicializacao do campo
	NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
	.T.																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
	.T.																)	// 	[14]  L   Indica se o campo é virtual

	oStr3:AddField(  RetTitle("DHL_COD")												,;	// 	[01]  C   Titulo do campo
	RetTitle("DHL_COD")												,;	// 	[02]  C   ToolTip do campo
	"DHL_COD"														,;	// 	[03]  C   Id do Field
	TAMSX3("DHL_COD")[3]															,;	// 	[04]  C   Tipo do campo
	TAMSX3("DHL_COD")[1]											,;	// 	[05]  N   Tamanho do campo
	TAMSX3("DHL_COD")[2]																,;	// 	[06]  N   Decimal do campo
	NIL															,;	// 	[07]  B   Code-block de validação do campo
	NIL															,;	// 	[08]  B   Code-block de validação When do campo
	NIL															,;	//	[09]  A   Lista de valores permitido do campo
	.F.															,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
	NIL															,;	//	[11]  B   Code-block de inicializacao do campo
	NIL															,;	//	[12]  L   Indica se trata-se de um campo chave
	.T.															,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
	.T.															)	// 	[14]  L   Indica se o campo é virtual

	//Campo Moeda quando na área de informações sobre aprovar
	oStr3:AddField("Moeda"																	,;	// 	[01]  C   Titulo do campo
					"Moeda"															,;	// 	[02]  C   ToolTip do campo
					"AK_DMOEDA"														,;	// 	[03]  C   Id do Field
					"C"																,;	// 	[04]  C   Tipo do campo
					10																	,;	// 	[05]  N   Tamanho do campo
					0																	,;	// 	[06]  N   Decimal do campo
					NIL																,;	// 	[07]  B   Code-block de validação do campo
					{||.F.}																,;	// 	[08]  B   Code-block de validação When do campo
					NIL																,;	//	[09]  A   Lista de valores permitido do campo
					.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
					{||cMoedaAtual}													,;	//	[11]  B   Code-block de inicializacao do campo
					NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
					NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
	.T.																)	// 	[14]  L   Indica se o campo é virtual

	oStr3:AddField(  RetTitle("DHL_DESCRI")												,;	// 	[01]  C   Titulo do campo
	RetTitle("DHL_DESCRI")													,;	// 	[02]  C   ToolTip do campo
	"DHL_DESCRI"														,;	// 	[03]  C   Id do Field
	TAMSX3("DHL_DESCRI")[3]															,;	// 	[04]  C   Tipo do campo
	TAMSX3("DHL_DESCRI")[1]											,;	// 	[05]  N   Tamanho do campo
	TAMSX3("DHL_DESCRI")[2]																,;	// 	[06]  N   Decimal do campo
	NIL															,;	// 	[07]  B   Code-block de validação do campo
	NIL															,;	// 	[08]  B   Code-block de validação When do campo
	NIL															,;	//	[09]  A   Lista de valores permitido do campo
	.F.															,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
	NIL															,;	//	[11]  B   Code-block de inicializacao do campo
	NIL															,;	//	[12]  L   Indica se trata-se de um campo chave
	.T.															,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
	.T.															)	// 	[14]  L   Indica se o campo é virtual

	//Campo Moeda no Grid da página, quando o tipo for Solicitação de Compra ou Nota Fiscal
	If (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb) .Or. SCR->CR_TIPO == 'IM'
		oStr4:AddField(	"Selecione"														,;	// 	[01]  C   Titulo do campo
		" "																,;	// 	[02]  C   ToolTip do campo
		"X_C_MARCA"														,;	// 	[03]  C   Id do Field
		"L"																,;	// 	[04]  C   Tipo do campo
		1																,;	// 	[05]  N   Tamanho do campo
		0																,;	// 	[06]  N   Decimal do campo
		FwBuildFeature(STRUCT_FEATURE_VALID, "AlwaysTrue()")			,;	// 	[07]  B   Code-block de validação do campo
		FwBuildFeature(STRUCT_FEATURE_WHEN, "AlwaysTrue()")				,;	// 	[08]  B   Code-block de validação When do campo
		{}																,;	//	[09]  A   Lista de valores permitido do campo
		.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
		FWBuildFeature( STRUCT_FEATURE_INIPAD, ".T.")					,;	//	[11]  B   Code-block de inicializacao do campo
		NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
		.T.																)	// 	[14]  L   Indica se o campo é virtualcampo
	EndIf

	If SCR->CR_TIPO $ "PC|NF|IP|SC|AE"
		oStr4:AddField("Moeda"																	,;	// 	[01]  C   Titulo do campo
						"Moeda"															,;	// 	[02]  C   ToolTip do campo
						"X_DMOEDA"														,;	// 	[03]  C   Id do Field
						"N"																,;	// 	[04]  C   Tipo do campo
						2																	,;	// 	[05]  N   Tamanho do campo
						0																	,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						{||.F.}																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
		.T.																)	// 	[14]  L   Indica se o campo é virtualcampo
	EndIf

	If SCR->CR_TIPO == "NF"
		oStr4:AddField(	RetTitle("C7_QUANT")									,;	// 	[01]  C   Titulo do campo
		RetTitle("C7_QUANT")									,;	// 	[02]  C   ToolTip do campo
		"C7_QUANT"												,;	// 	[03]  C   Id do Field
		TAMSX3("C7_QUANT")[3]									,;	// 	[04]  C   Tipo do campo
		TAMSX3("C7_QUANT")[1]									,;	// 	[05]  N   Tamanho do campo
		TAMSX3("C7_QUANT")[2]									,;	// 	[06]  N   Decimal do campo
		NIL														,;	// 	[07]  B   Code-block de validacao do campo
		NIL														,;	// 	[08]  B   Code-block de validacao When do campo
		NIL														,;	//	[09]  A   Lista de valores permitido do campo
		NIL														,;	//	[10]  L   Indica se o campo tem preenchimento obrigatorio
		NIL														,;	//	[11]  B   Code-block de inicializacao do campo
		NIL														,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL														,;	//	[13]  L   Indica se o campo pode receber valor em uma operacao de update
		NIL														)	// 	[14]  L   Indica se o campo e virtual

		oStr4:AddField(	RetTitle("C7_PRECO")									,;	// 	[01]  C   Titulo do campo
		RetTitle("C7_PRECO")									,;	// 	[02]  C   ToolTip do campo
		"C7_PRECO"												,;	// 	[03]  C   Id do Field
		TAMSX3("C7_PRECO")[3]									,;	// 	[04]  C   Tipo do campo
		TAMSX3("C7_PRECO")[1]									,;	// 	[05]  N   Tamanho do campo
		TAMSX3("C7_PRECO")[2]									,;	// 	[06]  N   Decimal do campo
		NIL														,;	// 	[07]  B   Code-block de validacao do campo
		NIL														,;	// 	[08]  B   Code-block de validacao When do campo
		NIL														,;	//	[09]  A   Lista de valores permitido do campo
		NIL														,;	//	[10]  L   Indica se o campo tem preenchimento obrigatorio
		NIL														,;	//	[11]  B   Code-block de inicializacao do campo
		NIL														,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL														,;	//	[13]  L   Indica se o campo pode receber valor em uma operacao de update
		NIL														)	// 	[14]  L   Indica se o campo e virtual

		oStr4:AddField(	RetTitle("C7_QUJE")									,;	// 	[01]  C   Titulo do campo
		RetTitle("C7_QUJE")									,;	// 	[02]  C   ToolTip do campo
		"C7_QUJE"												,;	// 	[03]  C   Id do Field
		TAMSX3("C7_QUJE")[3]									,;	// 	[04]  C   Tipo do campo
		TAMSX3("C7_QUJE")[1]									,;	// 	[05]  N   Tamanho do campo
		TAMSX3("C7_QUJE")[2]									,;	// 	[06]  N   Decimal do campo
		NIL														,;	// 	[07]  B   Code-block de validacao do campo
		NIL														,;	// 	[08]  B   Code-block de validacao When do campo
		NIL														,;	//	[09]  A   Lista de valores permitido do campo
		NIL														,;	//	[10]  L   Indica se o campo tem preenchimento obrigatorio
		NIL														,;	//	[11]  B   Code-block de inicializacao do campo
		NIL														,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL														,;	//	[13]  L   Indica se o campo pode receber valor em uma operacao de update
		NIL														)	// 	[14]  L   Indica se o campo e virtual

		oStr4:AddField(	"Divergência"											,;	// 	[01]  C   Titulo do campo
						"Divergência"											,;	// 	[02]  C   ToolTip do campo
						"DIVERG"												,;	// 	[03]  C   Id do Field
						"C"														,;	// 	[04]  C   Tipo do campo
						30														,;	// 	[05]  N   Tamanho do campo
						0														,;	// 	[06]  N   Decimal do campo
						NIL														,;	// 	[07]  B   Code-block de validacao do campo
						NIL														,;	// 	[08]  B   Code-block de validacao When do campo
						NIL														,;	//	[09]  A   Lista de valores permitido do campo
						NIL														,;	//	[10]  L   Indica se o campo tem preenchimento obrigatorio
						NIL														,;	//	[11]  B   Code-block de inicializacao do campo
						NIL														,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL														,;	//	[13]  L   Indica se o campo pode receber valor em uma operacao de update
		NIL														)	// 	[14]  L   Indica se o campo e virtual
	EndIf

	oModel := MPFormModel():New('MATA094',/*PreModel*/, {|oModel| A094TudoOk(oModel)}, { |oModel| A094Commit( oModel ) },/*Cancel*/)
	oModel:SetDescription("Aprovação de Documentos")

	oModel:addFields('FieldSCR',,oStr1)
	oModel:addFields('FieldSAK','FieldSCR',oStr3)

	oModel:SetRelation("FieldSAK",{{"AK_FILIAL",'xFilial("SAK")'},{"AK_COD","CR_APROV"}},SAK->(IndexKey(1)))

	If cOperID == OP_REJ
		oStr1:SetProperty( 'CR_OBS' , MODEL_FIELD_OBRIGAT,.T.)
	EndIf

	If SCR->CR_TIPO $ 'IP|SA|IC|IM|IR' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)
		oModel:addFields('FieldDBL','FieldSCR',oStr2)

		oModel:SetRelation("FieldDBL",{{"DBL_FILIAL",'xFilial("DBL")'},{"DBL_GRUPO","CR_GRUPO"},{"DBL_ITEM","CR_ITGRP"}},DBL->(IndexKey(1)))

		If SCR->CR_TIPO == "IP"
			oModel:addGrid('DBMDETAIL','FieldSCR',oStrDBM)
			oModel:addGrid('GridDoc', 'DBMDETAIL', oStr4)
			oModel:setRelation("DBMDETAIL",{{'DBM_FILIAL','xFilial("DBM")'},{"DBM_TIPO","CR_TIPO"},{"DBM_NUM", "CR_NUM"}}, DBM->(IndexKey(1)))
			oModel:SetRelation("GridDoc",{{"C7_FILIAL",'xFilial("SC7")'},{"C7_NUM","DBM_NUM"}, {"C7_ITEM", "DBM_ITEM"}},SC7->(IndexKey(1)))

			//Posiciona no grupo da entidade contabil
			DBL->(dbSeek(xFilial('DBL')+SCR->(CR_GRUPO+CR_ITGRP)))

			//Filtros das entidades contabeis conforme a tabela DBL
			aFiltroSC7 := {}
			Aeval(aCamposC7,{|a,i|Aadd(aFiltroSC7,{a,"'"+DBL->(FieldGet(FieldPos(aCamposDBL[i]))) +"'"} ) })
			oModel:GetModel('GridDoc'):SetLoadFilter( aFiltroSC7 )
		Else
			oModel:addGrid('GridDoc','FieldSCR',oStr4)
		Endif

		oModel:getModel('GridDoc'):SetOnlyQuery(.T.)
		oModel:getModel('FieldDBL'):SetOnlyQuery(.T.)
		oModel:getModel('FieldDBL'):SetDescription("Dados das Entidades Contábeis")
		oModel:getModel('GridDoc'):SetDescription("Itens")
		// Aumenta numero maximo de linha das GRID's
		oModel:GetModel( "GridDoc" ):SetMaxLine( 9999 )
	ElseIf SCR->CR_TIPO $ 'PC|AE'
		oModel:addGrid('GridDoc','FieldSCR',oStr4,/*bLinePre*/,,,,bLoad)
		oModel:getModel('GridDoc'):SetOnlyQuery(.T.)
		oModel:getModel('GridDoc'):SetDescription("Itens")
		// Aumenta numero maximo de linha das GRID's
		oModel:GetModel( "GridDoc" ):SetMaxLine( 9999 )
	ElseIf SCR->CR_TIPO $ 'NF|CP'
		oModel:addGrid('GridDoc','FieldSCR',oStr4)
		oModel:getModel('GridDoc'):SetOnlyQuery(.T.)
		oModel:getModel('GridDoc'):SetDescription("Itens")
		// Aumenta numero maximo de linha das GRID's
		oModel:GetModel( "GridDoc" ):SetMaxLine( 9999 )
	ElseIf SCR->CR_TIPO $ 'PV|DV'
		oModel:addGrid('GridDoc','FieldSCR',oStr4,/*bLinePre*/,,,,bLoad)
		oModel:getModel('GridDoc'):SetOnlyQuery(.T.)
		oModel:getModel('GridDoc'):SetDescription("Itens")
		// Aumenta numero maximo de linha das GRID's
		oModel:GetModel( "GridDoc" ):SetMaxLine( 9999 )
	EndIf

	CNCCfgMdl(oModel)/*Configura o modelo da CNC p/ documentos oriundos do GCT*/

	oModel:SetPrimaryKey( {} ) //Obrigatorio setar a chave primaria (mesmo que vazia)

	oModel:getModel('FieldSAK'):SetOnlyQuery(.T.)
	oModel:getModel('FieldSCR'):SetDescription("Detalhes da Aprovação")

	//--------------------------------------
	//		Validacao para nao permitir execucao de registros ja processados
	//--------------------------------------
	oModel:SetVldActivate( {|oModel| A094VlMod(oModel) } )

	//--------------------------------------
	//		Realiza carga dos grids antes da exibicao
	//--------------------------------------
	oModel:SetActivate( { |oModel| A094FilPrd( oModel, aFiltroSC7 ) } )

Return oModel

Static function a094Cancel()
Return(.F.)
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Definição do interface

@author leonardo.quintania

@since 27/08/2013
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function ViewDef()
	Local oView  := Nil
	Local oModel := FWLoadModel("ZCOMF357")
	Local oStr1  := FWFormStruct(2,'SCR',{|cCampo| AllTrim(cCampo) $ "CR_NUM|CR_TOTAL|CR_EMISSAO|CR_DATALIB|CR_OBS"})
	Local oStr2  := FWFormStruct(2,'DBL',{|cCampo| !AllTrim(cCampo) $ "DBL_GRUPO|DBL_ITEM"})
	Local oStr3  := FWFormStruct(2,'SAK',{|cCampo| AllTrim(cCampo) $ "AK_NOME|AK_LIMITE|AK_TIPO"})
	Local oStr4  := NIL
	Local lAlcSolCtb := SuperGetMv("MV_APRSCEC",.F.,.F.)
	Local cMT094CPC  := ""
	Local cCampoPC   := ""
	Local cMT094CCR  := ""
	Local aMT094CCR	:= {}
	Local nI			:= 0
	Local aFieldAgro	:= {} // Documentos do modulo Agro
	Local afieldPro     := {} // Documentos do modulo Agro
	Local cCpoAddC3		:= SuperGetMv("MV_C094C3",.F.,"")
	Local cC7JustFi		:= iif( SC7->(fieldPos("C7_JUSTIFI")) > 0, "|C7_JUSTIFI", "" )
	Local cDescCli 		:= ""

	If (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb) .Or. SCR->CR_TIPO == 'IM'
		oModel:GetModel('GridDoc'):GetStruct():SetProperty('*', MODEL_FIELD_WHEN, { || .F. } )
		oModel:GetModel('GridDoc'):GetStruct():SetProperty('X_C_MARCA', MODEL_FIELD_WHEN, { || .t. } )
	EndIf

	If ExistBlock("MT094CPC")
		cCampoPC := ExecBlock( "MT094CPC", .f., .f.)
		cMT094CPC +=  IIF(VALTYPE(cCampoPC) == 'C',cCampoPC,'')
	Endif

	If ExistBlock("MT094CCR")
		cCampoPC := ExecBlock( "MT094CCR", .f., .f.)
		cMT094CCR +=  IIF(VALTYPE(cCampoPC) == 'C',cCampoPC,'')
	Endif

	If SCR->CR_TIPO $ 'IP|PC|AE'
	oStr4:= FWFormStruct(2,'SC7',{|cCampo| AllTrim(cCampo) $ "C7_ITEM|C7_PRODUTO|C7_DESCRI|C7_UM|C7_SEGUM|C7_QUANT|C7_PRECO|C7_TOTAL|C7_QTSEGUM|C7_VALFRE|C7_DESPESA|C7_SEGURO|C7_VALEMB|C7_VALIPI|C7_ICMSRET|C7_CODITE|C7_CODGRP" + cC7JustFi})
		oStr4:RemoveField( 'C7_DESC' )
	ElseIf SCR->CR_TIPO == 'SA'
		oStr4:= FWFormStruct(2,'SCP',{|cCampo| AllTrim(cCampo) $ "CP_ITEM|CP_PRODUTO|CP_DESCRI|CP_UM|CP_SEGUM|CP_QUANT|CP_QTSEGUM"})
	ElseIf SCR->CR_TIPO == 'SC'
		oStr4:= FWFormStruct(2,'SC1',{|cCampo| AllTrim(cCampo) $ "C1_ITEM|C1_PRODUTO|C1_DESCRI|C1_UM|C1_SEGUM|C1_QUANT|C1_QTSEGUM"})
	ElseIf SCR->CR_TIPO $ 'IC|IR'
		oStr4:= FWFormStruct(2,'CNB',{|cCampo| AllTrim(cCampo) $ "CNB_ITEM|CNB_PRODUT|CNB_DESCRI|CNB_QUANT|CNB_VLUNIT|CNB_VLTOT|CNB_CC|CNB_CONTA|CNB_ITEMCT|CNB_CLVL"})
	ElseIf SCR->CR_TIPO $ 'IM'
		oStr4:= FWFormStruct(2,'CNE',{|cCampo| AllTrim(cCampo) $ "CNE_ITEM|CNE_PRODUT|CNE_QUANT|CNE_VLUNIT|CNE_VLTOT|CNE_CC|CNE_CONTA|CNE_ITEMCT|CNE_CLVL"})
	ElseIf SCR->CR_TIPO $ 'NF'
		oStr4:= FWFormStruct(2,'SD1',{|cCampo| AllTrim(cCampo) $ "D1_ITEM|D1_COD|D1_QUANT|D1_VUNIT|D1_PEDIDO|D1_ITEMPC"})
	Elseif SCR->CR_TIPO == "CP" //Contrato Parceria
		oStr4:= FWFormStruct(2,'SC3',{|cCampo| AllTrim(cCampo) $ "C3_ITEM|C3_PRODUTO|C3_UM|C3_SEGUM|C3_QUANT|C3_QTSEGUM" + Iif(!Empty(cCpoAddC3),"|"+ cCpoAddC3,"")})
	Elseif SCR->CR_TIPO $ 'PV|DV'
		oStr4:= FWFormStruct(2,'SC6',{|cCampo| AllTrim(cCampo) $ "C6_ITEM|C6_PRODUTO|C6_DESCRI|C6_UM|C6_SEGUM|C6_QTDVEN|C6_UNSVEN|C6_PRCVEN|C6_VALOR|C6_DESCONT|C6_VALDESC"})
	EndIf

	If !(SCR->CR_TIPO $ 'SC|SA|CT|RV|MD|IM|IR|IC|A1|A2|PV|DV')
		//-- Campo fornecedor para tipos diferentes de SA e SC
		oStr1:AddField("CR_FORNECE"													,;	// [01]  C   Nome do Campo
		"10"																,;	// [02]  C   Ordem
		"Provedor"															,;	// [03]  C   Titulo do campo//"Descrição"
		"Provedor"															,;	// [04]  C   Descricao do campo//"Descrição"
		NIL																	,;	// [05]  A   Array com Help
		"C"																	,;	// [06]  C   Tipo do campo
		""																	,;	// [07]  C   Picture
		NIL																	,;	// [08]  B   Bloco de Picture Var
		NIL																	,;	// [09]  C   Consulta F3
		.F.																	,;	// [10]  L   Indica se o campo é alteravel
		NIL																	,;	// [11]  C   Pasta do campo
		NIL																	,;	// [12]  C   Agrupamento do campo
		NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
		NIL																	,;	// [15]  C   Inicializador de Browse
		.T.																	,;	// [16]  L   Indica se o campo é virtual
		NIL																	,;	// [17]  C   Picture Variavel
		NIL																	)	// [18]  L   Indica pulo de linha após o campo
	EndIf

	If SCR->CR_TIPO $ 'PV|DV' //-- Cliente para Pedido de Vendas - Faturamento

		SC5->(dbSetOrder(1))
		If SC5->(MsSeek(FwxFilial("SC5")+AllTrim(SCR->CR_NUM)))
			If !(SC5->C5_TIPO $ "D")
				cDescCli := "Cliente" //Cliente
			Else
				cDescCli := "Fornecedor" //Fornecedor
			EndIf
		EndIf

		oStr1:AddField("CR_FORNECE"															,;	// [01]  C   Nome do Campo
						"10"																,;	// [02]  C   Ordem
						cDescCli															,;	// [03]  C   Titulo do campo//"Descrição"
						cDescCli															,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						"C"																	,;	// [06]  C   Tipo do campo
						""																	,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo
	EndIf

	//Campo de Moeda na primeira área da págin, onde mostra as informações da alçada
	oStr1:AddField(		"CR_DMOEDA"															,;	// [01]  C   Nome do Campo
	"12"																,;	// [02]  C   Ordem
	"Moeda"																,;	// [03]  C   Titulo do campo//"Descrição"
	"Moeda"																,;	// [04]  C   Descricao do campo//"Descrição"
	NIL																	,;	// [05]  A   Array com Help
	"C"																	,;	// [06]  C   Tipo do campo
	"@!"																,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.F.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	If !(SCR->CR_TIPO $ 'CT')
		oStr1:RemoveField('CR_TOTAL')

		oStr1:AddField(	"CR_DTOTAL"															,;	// [01]  C   Nome do Campo
		"09"																,;	// [02]  C   Ordem
		"Total"																,;	// [03]  C   Titulo do campo//"Descrição"
		"Total"																,;	// [04]  C   Descricao do campo//"Descrição"
		NIL																	,;	// [05]  A   Array com Help
		TamSx3("CR_TOTAL")[3]												,;	// [06]  C   Tipo do campo
		X3Picture("CR_TOTAL")												,;	// [07]  C   Picture
		NIL																	,;	// [08]  B   Bloco de Picture Var
		NIL																	,;	// [09]  C   Consulta F3
		.F.																	,;	// [10]  L   Indica se o campo é alteravel
		NIL																	,;	// [11]  C   Pasta do campo
		NIL																	,;	// [12]  C   Agrupamento do campo
		NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
		NIL																	,;	// [15]  C   Inicializador de Browse
		.T.																	,;	// [16]  L   Indica se o campo é virtual
		NIL																	,;	// [17]  C   Picture Variavel
		NIL																	)	// [18]  L   Indica pulo de linha após o campo
	Endif

	If !Empty(cMT094CCR)
		aMT094CCR := Separa(cMT094CCR,"|")
		For nI := 1 To Len(aMT094CCR)
			If !Empty(aMT094CCR[nI]) .And. Upper(SubStr(aMT094CCR[nI], 1, 2)) == "CR"
				oStr1:AddField(aMT094CCR[nI]												,;	// [01]  C   Nome do Campo
				X3Ordem(aMT094CCR[nI])											,;	// [02]  C   Ordem
				RetTitle(aMT094CCR[nI])											,;	// [03]  C   Titulo do campo//"Descrição"
				RetTitle(aMT094CCR[nI])											,;	// [04]  C   Descricao do campo//"Descrição"
				NIL																	,;	// [05]  A   Array com Help
				TamSx3(aMT094CCR[nI])[3]											,;	// [06]  C   Tipo do campo
				PesqPict("SCR",aMT094CCR[nI])										,;	// [07]  C   Picture
				NIL																	,;	// [08]  B   Bloco de Picture Var
				NIL																	,;	// [09]  C   Consulta F3
				.F.																	,;	// [10]  L   Indica se o campo é alteravel
				NIL																	,;	// [11]  C   Pasta do campo
				NIL																	,;	// [12]  C   Agrupamento do campo
				NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
				NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
				NIL																	,;	// [15]  C   Inicializador de Browse
				.T.																	,;	// [16]  L   Indica se o campo é virtual
				NIL																	,;	// [17]  C   Picture Variavel
				NIL																	)	// [18]  L   Indica pulo de linha após o campo
			Endif
		Next nI
	Endif

	If !Empty(cMT094CPC) .And. SCR->CR_TIPO $ "PC|IP|AE"
		aMT094CPC := Separa(cMT094CPC,"|")
		For nI := 1 To Len(aMT094CPC)
			If !Empty(aMT094CPC[nI]) .And. Upper(SubStr(aMT094CPC[nI], 1, 2)) == "C7"
				oStr4:AddField(aMT094CPC[nI]												,;	// [01]  C   Nome do Campo
				X3Ordem(aMT094CPC[nI])											,;	// [02]  C   Ordem
				RetTitle(aMT094CPC[nI])											,;	// [03]  C   Titulo do campo//"Descrição"
				RetTitle(aMT094CPC[nI])											,;	// [04]  C   Descricao do campo//"Descrição"
				NIL																	,;	// [05]  A   Array com Help
				TamSx3(aMT094CPC[nI])[3]											,;	// [06]  C   Tipo do campo
						AllTrim(GetSx3Cache(aMT094CPC[nI],"X3_PICTURE"))					,;	// [07]  C   Picture
				NIL																	,;	// [08]  B   Bloco de Picture Var
				NIL																	,;	// [09]  C   Consulta F3
				.F.																	,;	// [10]  L   Indica se o campo é alteravel
				NIL																	,;	// [11]  C   Pasta do campo
				NIL																	,;	// [12]  C   Agrupamento do campo
				NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
				NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
				NIL																	,;	// [15]  C   Inicializador de Browse
				Iif(GetSx3Cache(aMT094CPC[nI], "X3_CONTEXT")=="V",.T.,.F.)			,;	// [16]  L   Indica se o campo é virtual
				NIL																	,;	// [17]  C   Picture Variavel
				NIL																	)	// [18]  L   Indica pulo de linha após o campo
			Endif
		Next nI
	Endif

	If SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro

		If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
			If OGXUtlOrig() .AND. FindFunction("OGX701AALC")
				//Retorna um array com os dado para adicionar no oStruct
				aFieldAgro := AGRXCOM9( SCR->CR_NUM, SCR->CR_TIPO, SCR->(RECNO()) )

				//retorna um array com os dados para realizar o property dos campos
				afieldPro  := AGRXCOM10( SCR->CR_NUM, SCR->CR_TIPO, SCR->(RECNO()) )

				For nI := 1 To Len(afieldPro)
					oStr1:SetProperty(afieldPro[nI][1], afieldPro[nI][2], afieldPro[nI][3])
				Next nI

				For nI := 1 To Len(aFieldAgro)
					oStr1:AddField(aFieldAgro[nI][01]	,;	// [01]  C   Nome do Campo
					aFieldAgro[nI][02]	,;	// [02]  C   Ordem
					aFieldAgro[nI][03]	,;	// [03]  C   Titulo do campo//"Descrição"
					aFieldAgro[nI][04]	,;	// [04]  C   Descricao do campo//"Descrição"
					aFieldAgro[nI][05]	,;	// [05]  A   Array com Help
					aFieldAgro[nI][06]	,;	// [06]  C   Tipo do campo
					aFieldAgro[nI][07]	,;	// [07]  C   Picture
					aFieldAgro[nI][08]	,;	// [08]  B   Bloco de Picture Var
					aFieldAgro[nI][09]	,;	// [09]  C   Consulta F3
					aFieldAgro[nI][10]	,;	// [10]  L   Indica se o campo é alteravel
					aFieldAgro[nI][11]	,;	// [11]  C   Pasta do campo
					aFieldAgro[nI][12]	,;	// [12]  C   Agrupamento do campo
					aFieldAgro[nI][13]	,;	// [13]  A   Lista de valores permitido do campo (Combo)
					aFieldAgro[nI][14]	,;	// [14]  N   Tamanho maximo da maior opção do combo
					aFieldAgro[nI][15]	,;	// [15]  C   Inicializador de Browse
					aFieldAgro[nI][16]	,;	// [16]  L   Indica se o campo é virtual
					aFieldAgro[nI][17]	,;	// [17]  C   Picture Variavel
					aFieldAgro[nI][18]	)	// [18]  L   Indica pulo de linha após o campo
				Next nI
			Endif
		EndIf

	EndIf

	//-- Campo Saldo na Data
	oStr3:AddField("AK_SLDDATE"														,;	// [01]  C   Nome do Campo
	"11"																,;	// [02]  C   Ordem
	"Saldo na Data"															,;	// [03]  C   Titulo do campo
	"Saldo na Data"															,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	"N"																	,;	// [06]  C   Tipo do campo
	PesqPict("SAK","AK_LIMITE")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.F.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	//-- Campo Saldo Após a Liberação
	oStr3:AddField("AK_SLDCALC"														,;	// [01]  C   Nome do Campo
	"12"																,;	// [02]  C   Ordem
	"Saldo Após Lib."															,;	// [03]  C   Titulo do campo
	"Saldo Após Lib."															,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	"N"																	,;	// [06]  C   Tipo do campo
	PesqPict("SAK","AK_LIMITE")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.F.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	oStr3:AddField("DHL_LIMMIN"														,;	// [01]  C   Nome do Campo
	"13"																,;	// [02]  C   Ordem
	RetTitle("DHL_LIMMIN")															,;	// [03]  C   Titulo do campo
	RetTitle("DHL_LIMMIN")															,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	TAMSX3("DHL_LIMMIN")[3]																	,;	// [06]  C   Tipo do campo
	PesqPict("DHL","DHL_LIMMAX")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	oStr3:AddField("DHL_LIMMAX"														,;	// [01]  C   Nome do Campo
	"14"																,;	// [02]  C   Ordem
	RetTitle("DHL_LIMMAX")															,;	// [03]  C   Titulo do campo
	RetTitle("DHL_LIMMAX")															,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	TAMSX3("DHL_LIMMAX")[3]																	,;	// [06]  C   Tipo do campo
	PesqPict("DHL","DHL_LIMMAX")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	oStr3:AddField("DHL_COD"														,;	// [01]  C   Nome do Campo
	"15"																,;	// [02]  C   Ordem
	RetTitle("DHL_COD")															,;	// [03]  C   Titulo do campo
	RetTitle("DHL_COD")															,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	TAMSX3("DHL_COD")[3]																	,;	// [06]  C   Tipo do campo
	PesqPict("DHL","DHL_COD")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	//Campo Moeda quando na área de informações sobre aprovar
	oStr3:AddField("AK_DMOEDA"													,;	// [01]  C   Nome do Campo
	"12"																,;	// [02]  C   Ordem
	"Moeda"															,;	// [03]  C   Titulo do campo//"Descrição"
	"Moeda"															,;	// [04]  C   Descricao do campo//"Descrição"
	NIL																	,;	// [05]  A   Array com Help
	"C"																	,;	// [06]  C   Tipo do campo
	"@!"																	,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.F.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	oStr3:AddField("DHL_DESCRI"														,;	// [01]  C   Nome do Campo
	"16"																,;	// [02]  C   Ordem
	RetTitle("DHL_DESCRI")												,;	// [03]  C   Titulo do campo
	RetTitle("DHL_DESCRI")												,;	// [04]  C   Descricao do campo
	NIL																	,;	// [05]  A   Array com Help
	TAMSX3("DHL_DESCRI")[3]												,;	// [06]  C   Tipo do campo
	PesqPict("DHL","DHL_DESCRI")										,;	// [07]  C   Picture
	NIL																	,;	// [08]  B   Bloco de Picture Var
	NIL																	,;	// [09]  C   Consulta F3
	.T.																	,;	// [10]  L   Indica se o campo é alteravel
	NIL																	,;	// [11]  C   Pasta do campo
	NIL																	,;	// [12]  C   Agrupamento do campo
	NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
	NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
	NIL																	,;	// [15]  C   Inicializador de Browse
	.T.																	,;	// [16]  L   Indica se o campo é virtual
	NIL																	,;	// [17]  C   Picture Variavel
	NIL																	)	// [18]  L   Indica pulo de linha após o campo

	//Campo Moeda no Grid da página, quando o tipo for Solicitação de Compra ou Nota Fiscal
	If (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb) .Or. SCR->CR_TIPO == 'IM'
		oStr4:AddField( "X_C_MARCA"															,;	// [01]  C   Nome do Campo
		"00"																,;	// [02]  C   Ordem
		"Selecione"															,;	// [03]  C   Titulo do campo//"Descrição"
		"Selecione"															,;	// [04]  C   Descricao do campo//"Descrição"
		NIL																	,;	// [05]  A   Array com Help
		"Check"																,;	// [06]  C   Tipo do campo
		NIL																	,;	// [07]  C   Picture
		NIL																	,;	// [08]  B   Bloco de Picture Var
		NIL																	,;	// [09]  C   Consulta F3
		.T.																	,;	// [10]  L   Indica se o campo é alteravel
		NIL																	,;	// [11]  C   Pasta do campo
		NIL																	,;	// [12]  C   Agrupamento do campo
		NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
		NIL																	,;	// [15]  C   Inicializador de Browse
		.T.																	,;	// [16]  L   Indica se o campo é virtual
		NIL																	,;	// [17]  C   Picture Variavel
		NIL																	)	// [18]  L   Indica pulo de linha após o campo
	EndIf

	If SCR->CR_TIPO $ "PC|NF|IP|SC|AE"
		oStr4:AddField("X_DMOEDA"													,;	// [01]  C   Nome do Campo
		"11"																,;	// [02]  C   Ordem
		"Moeda"															,;	// [03]  C   Titulo do campo//"Descrição"
		"Moeda"															,;	// [04]  C   Descricao do campo//"Descrição"
		NIL																	,;	// [05]  A   Array com Help
		"N"																	,;	// [06]  C   Tipo do campo
		"@!"																	,;	// [07]  C   Picture
		NIL																	,;	// [08]  B   Bloco de Picture Var
		NIL																	,;	// [09]  C   Consulta F3
		.F.																	,;	// [10]  L   Indica se o campo é alteravel
		NIL																	,;	// [11]  C   Pasta do campo
		NIL																	,;	// [12]  C   Agrupamento do campo
		NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
		NIL																	,;	// [15]  C   Inicializador de Browse
		.T.																	,;	// [16]  L   Indica se o campo é virtual
		NIL																	,;	// [17]  C   Picture Variavel
		NIL																	)	// [18]  L   Indica pulo de linha após o campo
	EndIf

	If SCR->CR_TIPO == "NF"
		oStr4:AddField(	"C7_QUANT"													,;	// [01]  C   Nome do Campo
		"96"														,;	// [02]  C   Ordem
		RetTitle("C7_QUANT")										,;	// [03]  C   Titulo do campo
		RetTitle("C7_QUANT")										,;	// [04]  C   Descricao do campo
		NIL															,;	// [05]  A   Array com Help
		TAMSX3("C7_QUANT")[3]										,;	// [06]  C   Tipo do campo
		PesqPict("SC7","C7_QUANT")								,;	// [07]  C   Picture
		NIL															,;	// [08]  B   Bloco de Picture Var
		NIL															,;	// [09]  C   Consulta F3
		NIL															,;	// [10]  L   Indica se o campo e alteravel
		NIL															,;	// [11]  C   Pasta do campo
		NIL															,;	// [12]  C   Agrupamento do campo
		NIL															,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL															,;	// [14]  N   Tamanho maximo da maior opcao do combo
		NIL															,;	// [15]  C   Inicializador de Browse
		NIL															,;	// [16]  L   Indica se o campo e virtual
		NIL															,;	// [17]  C   Picture Variavel
		NIL															)	// [18]  L   Indica pulo de linha apos o campo

		oStr4:AddField(	"C7_PRECO"													,;	// [01]  C   Nome do Campo
		"97"														,;	// [02]  C   Ordem
		RetTitle("C7_PRECO")										,;	// [03]  C   Titulo do campo
		RetTitle("C7_PRECO")										,;	// [04]  C   Descricao do campo
		NIL															,;	// [05]  A   Array com Help
		TAMSX3("C7_PRECO")[3]										,;	// [06]  C   Tipo do campo
		PesqPict("SC7","C7_PRECO")								,;	// [07]  C   Picture
		NIL															,;	// [08]  B   Bloco de Picture Var
		NIL															,;	// [09]  C   Consulta F3
		NIL															,;	// [10]  L   Indica se o campo e alteravel
		NIL															,;	// [11]  C   Pasta do campo
		NIL															,;	// [12]  C   Agrupamento do campo
		NIL															,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL															,;	// [14]  N   Tamanho maximo da maior opcao do combo
		NIL															,;	// [15]  C   Inicializador de Browse
		NIL															,;	// [16]  L   Indica se o campo e virtual
		NIL															,;	// [17]  C   Picture Variavel
		NIL															)	// [18]  L   Indica pulo de linha apos o campo

		oStr4:AddField(	"C7_QUJE"													,;	// [01]  C   Nome do Campo
		"98"														,;	// [02]  C   Ordem
		RetTitle("C7_QUJE")										,;	// [03]  C   Titulo do campo
		RetTitle("C7_QUJE")										,;	// [04]  C   Descricao do campo
		NIL															,;	// [05]  A   Array com Help
		TAMSX3("C7_QUJE")[3]										,;	// [06]  C   Tipo do campo
		PesqPict("SC7","C7_QUJE")								,;	// [07]  C   Picture
		NIL															,;	// [08]  B   Bloco de Picture Var
		NIL															,;	// [09]  C   Consulta F3
		NIL															,;	// [10]  L   Indica se o campo e alteravel
		NIL															,;	// [11]  C   Pasta do campo
		NIL															,;	// [12]  C   Agrupamento do campo
		NIL															,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL															,;	// [14]  N   Tamanho maximo da maior opcao do combo
		NIL															,;	// [15]  C   Inicializador de Browse
		NIL															,;	// [16]  L   Indica se o campo e virtual
		NIL															,;	// [17]  C   Picture Variavel
		NIL															)	// [18]  L   Indica pulo de linha apos o campo

		oStr4:AddField(	"DIVERG"													,;	// [01]  C   Nome do Campo
		"99"														,;	// [02]  C   Ordem
		"Divergência"													,;	// [03]  C   Titulo do campo
		"Divergência"													,;	// [04]  C   Descricao do campo
		NIL															,;	// [05]  A   Array com Help
		"C"															,;	// [06]  C   Tipo do campo
		"@X"														,;	// [07]  C   Picture
		NIL															,;	// [08]  B   Bloco de Picture Var
		NIL															,;	// [09]  C   Consulta F3
		NIL															,;	// [10]  L   Indica se o campo e alteravel
		NIL															,;	// [11]  C   Pasta do campo
		NIL															,;	// [12]  C   Agrupamento do campo
		NIL															,;	// [13]  A   Lista de valores permitido do campo (Combo)
		NIL															,;	// [14]  N   Tamanho maximo da maior opcao do combo
		NIL															,;	// [15]  C   Inicializador de Browse
		NIL															,;	// [16]  L   Indica se o campo e virtual
		NIL															,;	// [17]  C   Picture Variavel
		NIL															)	// [18]  L   Indica pulo de linha apos o campo
	EndIf

	SAL->(dbSetOrder(3))
	SAL->(MsSeek(xFilial("SAL")+SCR->(CR_GRUPO+CR_APROV)))

	If SAL->AL_LIBAPR == "V"
		oStr3:RemoveField("AK_SLDCALC")
	EndIF

	If lLGPD .And. !(SCR->CR_TIPO $ 'SC|SA|CT|RV|MD|IM|IR|IC|A1|A2|PV|DV')
		//oStr1:SetProperty( "CR_FORNECE" , MVC_VIEW_OBFUSCATED , OfuscaLGPD(,"A2_NOME") )
	Endif

	If lLGPD .And. (SCR->CR_TIPO $ 'PV|DV')
		If cDescCli == "Cliente"
		//	oStr1:SetProperty( "CR_FORNECE" , MVC_VIEW_OBFUSCATED , OfuscaLGPD(,"A1_NOME") )
		Else
		//	oStr1:SetProperty( "CR_FORNECE" , MVC_VIEW_OBFUSCATED , OfuscaLGPD(,"A2_NOME") )
		EndIf
	Endif

	oStr3:SetProperty( "AK_LIMITE" , MVC_VIEW_TITULO , RetTitle("DHL_LIMITE"))
	oStr3:SetProperty( "AK_TIPO"   , MVC_VIEW_TITULO , RetTitle("DHL_TIPO")  )

	oView := FWFormView():New()
	oView:showUpdateMsg(.F.)
	oView:showInsertMsg(.T.)

	oView:SetModel(oModel)
	oView:AddField('SCRField' , oStr1,'FieldSCR' )
	oView:AddField('SAKField' , oStr3,'FieldSAK' )

	If SCR->CR_TIPO $ 'IP|PC|IC|CT'
		oView:AddUserButton("Visualizar Cotação" ,'',{|| AViewQuote(SCR->CR_TIPO) } )
	EndIf
	If SCR->CR_TIPO $ 'IP|SA|IC|IR|IM' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)
		oView:AddField('DBLField' , oStr2,'FieldDBL' )
		oView:AddGrid('GridDoc'   , oStr4,'GridDoc')
	ElseIf SCR->CR_TIPO $ 'PC|NF|AE|CP'
		oView:AddGrid('GridDoc'   , oStr4,'GridDoc')
	ElseIf SCR->CR_TIPO $ 'PV|DV'
		oView:AddGrid('GridDoc'   , oStr4,'GridDoc')
	EndIf

	CNCCfgView(oView)/*Configura em <oView> o submodelo da CNC p/ documentos oriundos do GCT.*/

	If SCR->CR_TIPO $ 'IP|SA' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)
		oView:CreateHorizontalBox( 'CimaSCR' , 30)
		oView:CreateHorizontalBox( 'MeioDBL' , 25)
		oView:CreateHorizontalBox( 'MeioSAK' , 20)
		oView:CreateHorizontalBox( 'BaixoDOC', 25)
	ElseIf SCR->CR_TIPO $ 'IC|IR|IM'
		oView:CreateHorizontalBox( 'CimaSCR' , 34)
		oView:CreateHorizontalBox( 'MeioDBL' , 18)
		oView:CreateHorizontalBox( 'MeioSAK' , 18)
		oView:CreateHorizontalBox( 'BaixoDOC', 30)
	ElseIf SCR->CR_TIPO $ 'PC|AE|CP'
		oView:CreateHorizontalBox( 'CimaSCR' , 30)
		oView:CreateHorizontalBox( 'MeioSAK' , 20)
		oView:CreateHorizontalBox( 'BaixoDOC', 50)
	ElseIf SCR->CR_TIPO $ 'NF|CT|RV|MD'
		oView:CreateHorizontalBox( 'CimaSCR' , 40)
		oView:CreateHorizontalBox( 'MeioSAK' , 30)
		oView:CreateHorizontalBox( 'BaixoDOC', 30)
	ElseIf SCR->CR_TIPO $ 'PV|DV'
		oView:CreateHorizontalBox( 'CimaSCR' , 30)
		oView:CreateHorizontalBox( 'MeioSAK' , 20)
		oView:CreateHorizontalBox( 'BaixoDOC', 50)
	Else
		oView:CreateHorizontalBox( 'CimaSCR' , 50)
		oView:CreateHorizontalBox( 'MeioSAK' , 50)
	EndIf

	oView:SetOwnerView('SCRField','CimaSCR')
	oView:EnableTitleView('SCRField' , "Dados do Documento" )//"Dados do Documento"

	oView:SetOwnerView('SAKField','MeioSAK')
	oView:EnableTitleView('SAKField' , "Dados do Aprovador" ) //"Dados do Aprovador"
	oView:SetViewProperty('SAKField' , 'ONLYVIEW' )

	If SCR->CR_TIPO $ 'IP|SA' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)
		oView:SetOwnerView('DBLField','MeioDBL')
		oView:EnableTitleView('DBLField' , "Dados das Entidades Contábeis" ) //"Dados das Entidades Contábeis"
		oView:SetViewProperty('DBLField' , 'ONLYVIEW' )
		oView:SetOwnerView('GridDoc','BaixoDOC')
		oView:EnableTitleView('GridDoc' , "Itens" ) //"Itens"
		If SCR->CR_TIPO $ 'IP|SA'
			oView:SetViewProperty('GridDoc'  , 'ONLYVIEW' )
		EndIf
	ElseIf SCR->CR_TIPO $ 'IC|IR|IM'
		oView:SetOwnerView('DBLField','MeioDBL')
		oView:EnableTitleView('DBLField' , "Dados das Entidades Contábeis" ) //"Dados das Entidades Contábeis"
		oView:SetViewProperty('DBLField' , 'ONLYVIEW')
		oView:CreateFolder('FLDBAIXO','BaixoDOC')
		oView:AddSheet('FLDBAIXO','GRDITM',"Itens")
		oView:AddSheet('FLDBAIXO','GRDFOR',"Planilhas do Contrato")//Planilhas do Contrato
		oView:CreateHorizontalBox('BOXITM',100,,,'FLDBAIXO','GRDITM')
		oView:CreateHorizontalBox('BOXFOR',100,,,'FLDBAIXO','GRDFOR')
		oView:SetOwnerView('GridDoc','BOXITM')
		oView:SetOwnerView('GridFor','BOXFOR')
		If SCR->CR_TIPO $ 'IC|IR'
			oView:SetViewProperty('GridDoc'  , 'ONLYVIEW' )
		EndIf
		oView:SetViewProperty('GridFor','ONLYVIEW')
	ElseIf SCR->CR_TIPO $ 'PC|NF|AE|CP'
		oView:SetOwnerView('GridDoc','BaixoDOC')
		oView:EnableTitleView('GridDoc' , "Itens" ) //"Itens"
		oView:SetViewProperty('GridDoc'  , 'ONLYVIEW' )
	ElseIf SCR->CR_TIPO $ 'CT|RV|MD'
		oView:SetOwnerView('GridFor','BaixoDOC')
		oView:EnableTitleView('GridFor',"Planilhas do Contrato")//Planilhas do Contrato
		oView:SetViewProperty('GridFor','ONLYVIEW')
	ElseIf SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9"  // Documentos do modulo Agro
		oView:AddUserButton("Documento Emitido" ,'',{|| A097Visual(,,'2') } )
	ElseIf SCR->CR_TIPO $ 'PV|DV'
		oView:SetOwnerView('GridDoc','BaixoDOC')
		oView:EnableTitleView('GridDoc' , "Itens" ) //"Itens"
		oView:SetViewProperty('GridDoc'  , 'ONLYVIEW' )
		oView:SetNoInsertLine('GridDoc')
		oView:AddUserButton("Vis.Ped de Venda" ,'',{|| A097Visual(,,'2') },,,,.T.) //"Vis.Ped de Venda"
	EndIf

	oView:SetCloseOnOK({||.T.})

	If cOperID == OP_VIW
		oView:SetViewProperty("*", "ONLYVIEW")
	EndIf

oView:SetViewAction("ASKONCANCELSHOW", {|| a094Cancel()})

Return oView

//--------------------------------------------------------------------
/*/{Protheus.doc} AViewQuote()
Realiza a abertura da tela de Visualizar Cotação
@author Ali Ahmad
@since 30/09/2025
@version 1.0
@return Nil
/*/
//--------------------------------------------------------------------
Static Function AViewQuote(cTipo)

	Local cNumCot	:= SC7->C7_NUMCOT
	Local cFil 		:= SC7->C7_FILIAL
	Local cContra	:= ""

	Default cTipo 	:= "IP"

	If cTipo $ 'IC|CT'

		cContra := Left(SCR->CR_NUM, Len(CN9->CN9_NUMERO) )

		If CN9->(MsSeek(xFilial("CN9")+ cContra + CnGetRevAt(cContra)  )) //Posiciona no contrato da aprovação
			cNumCot := CN9->CN9_NUMCOT
			cFil	:= CN9->CN9_FILIAL
		EndIf
	EndIf

	If !Empty(cNumCot)
		DHU->(DbSetOrder(1))
		If DHU->(MsSeek(fwxFilial("DHU", cFil) + cNumCot))
			FWExecView("Visualizar Cotação", 'NFCCOTA', MODEL_OPERATION_VIEW) //-- Visualizar Cotação
		Else
			Help("",1,"VIEWQUOTE1",,"Somente cotações originadas no NFC poderão ser visualizadas.", 1,0) //-- Somente cotações originadas no NFC poderão ser visualizadas.
		EndIf
	Else
		Help("",1,"VIEWQUOTE2",,"Liberação não é proveniente de cotação.", 1,0) //-- Liberação não é proveniente de cotação.
	EndIf

Return Nil

//--------------------------------------------------------------------
/*/{Protheus.doc} A094FilPrd()
Realiza filtro para carregar os documentos com alcadas
@author Leonardo Quintania
@since 28/01/2013
@version 1.0
@return .T.
/*/
//--------------------------------------------------------------------
Static Function A094FilPrd(oModel, aFiltroSC7)

	Local oView		:= FWViewActive()
	Local oFieldSCR	:= oModel:GetModel("FieldSCR")
	Local oFieldSAK	:= oModel:GetModel("FieldSAK")
	Local oModelGrid:= oModel:GetModel("GridDoc")
	Local aSaldo	:= {}
	Local aCamposPE	:= {}
	Local cIdOption	:= cOperID
	Local cAprovS	:= ""
	Local cDocBkp	:= ""
	Local cContra	:= ""
	Local cRev		:= ""
	Local cNum		:= ""
	Local cPlan		:= ""
	Local cItem		:= ""
	Local cItemRa	:= ""
	Local nLinha	:= 1
	Local nQtdItPed := 0
	Local nTamC7Num	:= TamSX3("C7_NUM")[1]
	Local nTamCPNum	:= TamSX3("CP_NUM")[1]
	Local nTamC1Num	:= TamSX3("C1_NUM")[1]
	Local nTamF1Doc	:= TamSX3("F1_DOC")[1]
	Local nTamF1Ser	:= TamSX3("F1_SERIE")[1]
	Local nTamF1For	:= TamSX3("F1_FORNECE")[1]
	Local nTamF1Loj	:= TamSX3("F1_LOJA")[1]
	Local nTamD1Vun	:= TamSX3("D1_VUNIT")[2]
	Local nX		:= 0
	Local lAlcSolCtb:= SuperGetMv("MV_APRSCEC",.F.,.F.)
	Local lSeek     := .F.
	Local lQtd		:= .F.
	Local lVlr		:= .F.
	Local lTolerNeg := GetNewPar("MV_TOLENEG",.F.)
	Local cTolent	:= SuperGetMV("MV_TOLENT",.F.,"1")
	Local lDescTol	:= SuperGetMv("MV_DESCTOL",.F.,.F.)
	Local lMt094Cpc := ExistBlock("MT094CPC")
	Local aFieldAgro:= {} //
	Local nI
	Local nMoedaCalc:= 0			//Variável que receberá valor convertido da SCR->CR_TOTAL
	Local cDiverg   := ''
	Local lPrazo	:= .F.
	Local cCpoAddC3	:= SuperGetMv("MV_C094C3",.F.,"")
	Local lNfMotBloq	:= SCR->(FIELDPOS("CR_NFMOBLQ")) > 0
	Local aNfMotBloq 	:= {}
	Local cPed 			:= ""
	Local cItemNF 	    := ""
	Local cMotblq		:= ""
	Local cC7JustFi		:= iif( SC7->(fieldPos("C7_JUSTIFI")) > 0, ",C7_JUSTIFI", "" )
	Local cFornName		:= ""
	Local cCamposPE 	:= ""

	Local oQry    		As Object
	Local SD1TMP  		As Character
	Local cQuery 		As Character
	Local cBusca		As Character
	Local nOrder  		As Numeric
	Local lCm020Blq 	As Logical
	Local lAtuCR		:= .F. as Logical

	If SCR->CR_TIPO $ "NF"
		lAtuCR := A094DOCNF(SCR->(Recno())) //Ajustar legado para nova numeracao
		If lAtuCR
			SCR->(DbGoto(SCR->(Recno())))
			oFieldSCR:LoadValue("CR_NUM", SCR->CR_NUM)
		Endif
	Endif

	lCm020Blq := GetAPOInfo("COMA020.prw")[4] >= Ctod("12/08/2025")
	cBusca	  := ""

	SAK->(dbSetOrder(1))
	SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))

	SAL->(dbSetOrder(3))
	SAL->(MsSeek(xFilial("SAL")+SCR->(CR_GRUPO+CR_APROV)))

	If cOperID <> OP_VIW // impede que não seja carregado a data base no campo de dataliberação somente nos casos de visualização
		oFieldSCR:LoadValue("CR_DATALIB"  , dDataBase   ) //Gatilha Data de liberação
	EndIf

	if ExistBlock("MT094CPC")
		cCamposPE := ExecBlock("MT094CPC",.F.,.F.)
	endif

	If cIdOption == OP_TRA .Or. cIdOption == OP_SUP
		cAprovS:= SAK->AK_APROSUP
		If Empty(cAprovS)
			cAprovS := SAL->AL_APROSUP
		Endif
		SAK->(dbSetOrder(1))
		SAK->(MsSeek(xFilial("SAK")+cAprovS))
		aSaldo:= MaSalAlc(cAprovS,MaAlcDtRef(cAprovS,IIF(Empty(oFieldSCR:GetValue("CR_DATALIB")),dDataBase,oFieldSCR:GetValue("CR_DATALIB")))) //Calcula saldo na data
		If ValType(oView) == 'O'
			oView:EnableTitleView('SAKField' , "Dados do Superior" ) //Dados do Superior
		EndIf
	ElseIf cIdOption == OP_LIB .Or. cIdOption == OP_REJ .Or. cIdOption == OP_BLQ .Or. cIdOption == OP_VIW
		aSaldo:= MaSalAlc(SCR->CR_APROV,MaAlcDtRef(SCR->CR_APROV,IIF(Empty(oFieldSCR:GetValue("CR_DATALIB")),dDataBase,oFieldSCR:GetValue("CR_DATALIB")))) //Calcula saldo na data
		If ValType(oView) == 'O'
			oView:EnableTitleView('SAKField' , "Dados do Aprovador" ) //Dados do Aprovador
		EndIf
	EndIf

	oFieldSAK:LoadValue("AK_NOME"		, SAK->AK_NOME   )
	oFieldSAK:LoadValue("AK_LIMITE"		, SAK->AK_LIMITE )
	oFieldSAK:LoadValue("AK_TIPO"		, SAK->AK_TIPO   )
	oFieldSAK:LoadValue("AK_SLDDATE"  	, aSaldo[1]) //Calcula saldo na data com os dados do aprovador

	If cIdOption <> OP_VIW .Or. SCR->CR_STATUS == '02'
		// Se a moeda do documento for igual a moeda do aprovador, não faz conversão
		If SCR->CR_MOEDA == aSaldo[2]

	    	nMoedaCalc := SCR->CR_TOTAL

		Else //Se for moedas diferentes, faz a conversão

				nMoedaCalc := xMoeda(SCR->CR_TOTAL,; // Valor total do documento
							Iif(SCR->CR_TIPO != "NF",SCR->CR_MOEDA,1),; // Moeda do documento (se for NF, usa a moeda base)
							aSaldo[2],; 			// Moeda do aprovador
							SCR->CR_EMISSAO,; 		// Data de emissão do documento
							TamSX3('CR_TOTAL')[2],; // Tamanho decimal do CT_TOTAL
							SCR->CR_TXMOEDA) 		// Taxa da moeda do documento
		EndIf
		If SCR->CR_TIPO != "NF"
			oFieldSAK:LoadValue( "AK_SLDCALC", oFieldSAK:GetValue("AK_SLDDATE") - nMoedaCalc ) //Realiza calculo do saldo atual, subtraindo a quantidade do documento
		Else
				oFieldSAK:LoadValue( "AK_SLDCALC", oFieldSAK:GetValue("AK_SLDDATE")) //Mantem o saldo atual, pois alçada do tipo NF não deve ser consumido o saldo do aprovador
			EndIf
		Else
		nMoedaCalc := SCR->CR_TOTAL
		oFieldSAK:LoadValue( "AK_SLDCALC", oFieldSAK:GetValue("AK_SLDDATE") ) //na opção de visualizacao, não ha modificacao no valor de liberação.
	Endif

	DBselectArea("DHL")
	DHL->(DbSetOrder(1))
	DHL->(MsSeek(xFilial("DHL") + SAL->AL_PERFIL))
	oFieldSAK:LoadValue("DHL_COD"		, DHL->DHL_COD		)
	oFieldSAK:LoadValue("DHL_DESCRI"	, DHL->DHL_DESCRI	)
	oFieldSAK:LoadValue("DHL_LIMMAX"	, xMoeda(DHL->DHL_LIMMAX, DHL->DHL_MOEDA,aSaldo[2],SCR->CR_EMISSAO,TAMSX3('DHL_MOEDA')[2],SCR->CR_TXMOEDA))
	oFieldSAK:LoadValue("DHL_LIMMIN"	, xMoeda(DHL->DHL_LIMMIN, DHL->DHL_MOEDA,aSaldo[2],SCR->CR_EMISSAO,TAMSX3('DHL_MOEDA')[2],SCR->CR_TXMOEDA))

	If SCR->CR_TIPO $ 'IP|SA|IC|IR|IM' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)
		//--------------------------------------
		//		Configura modelo
		//--------------------------------------
		oModelGrid:SetNoInsertLine( .F. )
		oModelGrid:SetNoDeleteLine( .F. )

		//--------------------------------------
		//		Procura na tabela de Itens(DBM)
		//--------------------------------------
		A094GetDBM(SCR->CR_NUM, SCR->CR_ITGRP, SCR->CR_TIPCOM, SCR->CR_GRUPO, SCR->CR_USER, SCR->CR_APROV,,;
			(SCR->CR_TIPO == 'IM' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)))
	Endif
	If SCR->CR_TIPO $ 'SC|SA'
		oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)
	Endif
	If SCR->CR_TIPO $ 'PC|AE'

		//--------------------------------------
		//		Configura modelo
		//--------------------------------------
		oModelGrid:SetNoInsertLine( .F. )
		oModelGrid:SetNoDeleteLine( .F. )

		cFornName := Alltrim(GetAdvFVal("SA2","A2_NOME",fwxFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA,1))
		oFieldSCR:LoadValue("CR_FORNECE"  	,cFornName)
		oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)

	ElseIf SCR->CR_TIPO $ "NF"

		SD1TMP 		:= GetNextAlias()
		cQuery 		:= ""
		nOrder 		:= 1
		oQry 		:= Nil

		cQuery := " SELECT SD1.D1_ITEM, SD1.D1_COD, SD1.D1_QUANT, SD1.D1_VUNIT, SD1.D1_PEDIDO, SD1.D1_ITEMPC, SD1.D1_FORNECE, SD1.D1_LOJA, SD1.D1_EMISSAO,SD1.D1_DTDIGIT"
		cQuery += " FROM ? SD1 "
		cQuery += "	WHERE SD1.D_E_L_E_T_= ? "
		cQuery += " AND SD1.D1_FILIAL 	= ? "
		cQuery += "	AND SD1.D1_DOC = ? AND SD1.D1_SERIE = ? "
		cQuery += "	AND SD1.D1_FORNECE = ? AND SD1.D1_LOJA= ? "

		oQry := FWPreparedStatement():New()
		oQry:SetQuery(cQuery)

		oQry:SetNumeric(nOrder++,RetSqlName("SD1"))
		oQry:SetString(nOrder++,Space(1) )
		oQry:SetString(nOrder++,xFilial("SD1"))
		oQry:SetString(nOrder++,SubsTr(SCR->CR_NUM,1,nTamF1Doc))
		oQry:SetString(nOrder++,SubsTr(SCR->CR_NUM,(nTamF1Doc+1),nTamF1Ser))
		oQry:SetString(nOrder++,SubsTr(SCR->CR_NUM,(nTamF1Doc+nTamF1Ser+1),nTamF1For))
		oQry:SetString(nOrder++,SubsTr(SCR->CR_NUM,(nTamF1Doc+nTamF1Ser+nTamF1For+1),nTamF1Loj))

		cQuery    := oQry:GetFixQuery()
		SD1TMP := MpSysOpenQuery(cQuery,"SD1TMP")

		FreeObj(oQry)

		SF1->(DbSetOrder(1))
		If SF1->(DbSeek(xFilial("SF1")+Substr(SCR->CR_NUM,1,Len(SF1->F1_DOC+SF1->F1_SERIE+SF1->F1_FORNECE+SF1->F1_LOJA))))

			oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+SF1->F1_FORNECE+SF1->F1_LOJA ,"A2_NOME"))

			oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)

			if lNfMotBloq .and. !empty(SCR->CR_NFMOBLQ)
				aNfMotBloq := Separa(SCR->CR_NFMOBLQ, "|")
			endif

			While !SD1TMP->(EOF())
				If nLinha # 1
					oModelGrid:AddLine()
				EndIf
				oModelGrid:GoLine( nLinha )
				oModelGrid:LoadValue("D1_ITEM"		, SD1TMP->D1_ITEM    )
				oModelGrid:LoadValue("D1_COD" 	, SD1TMP->D1_COD )
				oModelGrid:LoadValue("D1_QUANT"	, SD1TMP->D1_QUANT  )
				oModelGrid:LoadValue("D1_VUNIT"		, SD1TMP->D1_VUNIT      )
				oModelGrid:LoadValue("D1_PEDIDO"		, SD1TMP->D1_PEDIDO   )
				oModelGrid:LoadValue("D1_ITEMPC"		, SD1TMP->D1_ITEMPC   )
				oModelGrid:LoadValue("X_DMOEDA"			, SF1->F1_MOEDA	 )
				SC7->(DbSetOrder(14))
				If SC7->(dbSeek(xFilEnt(xFilial("SC7"),"SC7")+Padr(SD1TMP->D1_PEDIDO,TamSX3("C7_NUM")[1])+PadR(SD1TMP->D1_ITEMPC,TamSX3("C7_ITEM")[1])))
					oModelGrid:LoadValue("C7_QUANT"  ,SC7->C7_QUANT)
					oModelGrid:LoadValue("C7_PRECO"		, SC7->C7_PRECO	)
					oModelGrid:LoadValue("C7_QUJE"		, SC7->C7_QUJE	)

					if lNfMotBloq .and. Len(aNfMotBloq) > 0
						cPed 	:= SD1TMP->D1_PEDIDO
						cItemNF := SD1TMP->D1_ITEMPC
						cMotblq := arrtokstr(aNfMotBloq)
						cBusca  := AllTrim(cPed) + AllTrim(cItemNF)

						if !Empty(cMotblq)
							cDiverg := ""

							//Tratamento para manter o comportamento legado, pois anteriormente era gravado apenas o item no motivo de bloqueio.
							If !lCM020Blq .Or. (lCM020Blq .and. SD1TMP->D1_DTDIGIT <= "20250812")
								cBusca := AllTrim(cItemNF)
							EndIf

							If cBusca+"Q" $ cMotblq
								cDiverg := "Quantidade"//"Quantidade"
							Endif

							If cBusca+"P" $ cMotblq
								cDiverg += If(!Empty(cDiverg),"/"+"Preço","Preço") //"Preço"
							Endif

							If cBusca+"E" $ cMotblq
								cDiverg += If(!Empty(cDiverg),"/"+ "Prz. Entrega","Prz. Entrega") //Prz. Entrega
							Endif

							If cBusca + "L" $ cMotblq
								cDiverg += If(!Empty(cDiverg), "/" + "Lote", "Lote") // "Lote"
							Endif

							oModelGrid:LoadValue("DIVERG"  ,OemToAnsi(cDiverg))//Motivo
						Endif
						If Empty(cDiverg)
							oModelGrid:LoadValue("DIVERG"  ,OemToAnsi("OK"))//OK
						endif
					else

						// Carrega o motivo do bloqueio por tolerancia de recebimento
						nQtdItPed := SC7->C7_QUANT-SC7->C7_QUJE
						lQtd := (SD1TMP->D1_QUANT > nQtdItPed) .Or. (lTolerNeg .And. (SD1TMP->D1_QUANT < nQtdItPed))
						lVlr := (SD1TMP->D1_VUNIT > xMoeda(SC7->C7_PRECO,SC7->C7_MOEDA,1,StoD(SD1TMP->D1_EMISSAO),nTamD1Vun,SC7->C7_TXMOEDA)) .Or. (lTolerNeg .And. (SD1TMP->D1_VUNIT < xMoeda(SC7->C7_PRECO,SC7->C7_MOEDA,1,SD1TMP->D1_EMISSAO,nTamD1Vun,SC7->C7_TXMOEDA)))

						If cTolent == "1"
							lPrazo := SC7->C7_DATPRF < StoD(SD1TMP->D1_EMISSAO)
						Elseif cTolent == "2"
							lPrazo := SC7->C7_DATPRF > StoD(SD1TMP->D1_EMISSAO)
						Elseif cTolent == "3"
							lPrazo := (SC7->C7_DATPRF < StoD(SD1TMP->D1_EMISSAO)) .Or. (SC7->C7_DATPRF > StoD(SD1TMP->D1_EMISSAO))
						Endif

						cDiverg:=''

						If lQtd .And. lVlr
							cDiverg := "Qtde/Preço"
						ElseIf lQtd
							cDiverg:="Quantidade"
						ElseIf lVlr .Or. (lDescTol .And. Round((SC7->C7_PRECO * SC7->C7_QUANT),2) > (SC7->C7_TOTAL - SC7->C7_VLDESC))
							cDiverg := "Preço"
						Elseif !lPrazo
							cDiverg:="Ok"
						EndIf

						If lPrazo
							If !Empty(cDiverg)
								cDiverg+='/'
							EndIf
							cDiverg+='Prz.Entr.'
						EndIf

						oModelGrid:LoadValue("DIVERG"  ,OemToAnsi(cDiverg))
					endif
				Else
					oModelGrid:LoadValue("DIVERG"  ,OemToAnsi("Sem Pedido"))
				EndIf
				nLinha++
				SD1TMP->(dbSkip())
			EndDo
		EndIf
	EndIf

	If SCR->CR_TIPO $ 'CP' //Contrato de Parceria
		If SC3->(dbSeek(xFilial("SC3")+ AllTrim(SCR->CR_NUM) ) )
			oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+SC3->C3_FORNECE+SC3->C3_LOJA ,"A2_NOME"))
			oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)

			oModelGrid:SetNoInsertLine( .F. )
			oModelGrid:SetNoDeleteLine( .F. )

			BeginSQL Alias "SC3TMP"
			SELECT SC3.C3_NUM,SC3.C3_ITEM, SC3.C3_PRODUTO,SC3.C3_UM,SC3.C3_SEGUM,SC3.C3_QUANT,SC3.C3_QTSEGUM
			FROM %Table:SC3% SC3
			WHERE SC3.C3_FILIAL=%xFilial:SC3% AND SC3.C3_NUM = %Exp:SCR->CR_NUM% AND ;
			SC3.%NotDel%
			EndSQL

			While !SC3TMP->(EOF())
				If nLinha # 1
					oModelGrid:AddLine()
				EndIf
				oModelGrid:GoLine( nLinha )
				oModelGrid:LoadValue("C3_ITEM"		, SC3TMP->C3_ITEM    )
				oModelGrid:LoadValue("C3_PRODUTO"	, SC3TMP->C3_PRODUTO  )
				oModelGrid:LoadValue("C3_UM"		, SC3TMP->C3_UM      )
				oModelGrid:LoadValue("C3_SEGUM"		, SC3TMP->C3_SEGUM   )
				oModelGrid:LoadValue("C3_QUANT"		, SC3TMP->C3_QUANT   )
				oModelGrid:LoadValue("C3_QTSEGUM"	, SC3TMP->C3_QTSEGUM	 )

				If !Empty(cCpoAddC3)
					aCpoAddC3 := Separa(cCpoAddC3,"|")
					If Len(aCpoAddC3) > 0 .And. SC3->(DbSeek(xFilial("SC3")+SC3TMP->C3_NUM+SC3TMP->C3_ITEM))
						For nX := 1 To Len(aCpoAddC3)
							If !Empty(aCpoAddC3[nX]) .And. Upper(SubStr(aCpoAddC3[nX], 1, 2)) == "C3"
								If GetSx3Cache(aCpoAddC3[nX], "X3_CONTEXT") == 'V' //caso seja virtual, carrega inicializador padrão
									oModelGrid:LoadValue(aCpoAddC3[nX],Padr(&(GetSx3Cache(aCpoAddC3[nX],"X3_RELACAO")),TamSX3(aCpoAddC3[nX])[1]))
								Else
									oModelGrid:LoadValue(aCpoAddC3[nX], SC3->(&(aCpoAddC3[nX])))
								EndIf
							EndIf
						Next nX
					Endif
				Endif

				nLinha++

				SC3TMP->(dbSkip())
			EndDo
		EndIf
	EndIf

	If SCR->CR_TIPO $ 'AE' //Autorzação de Entrega
		If SC7->(dbSeek(xFilial("SC7")+ AllTrim(SCR->CR_NUM) ) )
			oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA ,"A2_NOME"))
			oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)
		EndIf
	EndIf

	If SCR->CR_TIPO == 'IP'

		While !DBMTMP->(EOF())
			cNum	:= PADL(DBMTMP->DBM_NUM,nTamC7Num)
			cItem	:= AllTrim(DBMTMP-> DBM_ITEM)
			cItemRa:= AllTrim(DBMTMP-> DBM_ITEMRA)

			If SC7->(dbSeek(xFilial("SC7")+ cNum + cItem ) ) .AND. IIf(cIdOption == OP_VIW, .T., DBMTMP->DBM_APROV == "2")
				If cDocBkp <> cNum + cItem
					If oModelGrid:Length()<nLinha
						oModelGrid:AddLine()
					Endif
					oModelGrid:GoLine( nLinha )
					oModelGrid:LoadValue("C7_ITEM"		, SC7->C7_ITEM    )
					oModelGrid:LoadValue("C7_PRODUTO" 	, SC7->C7_PRODUTO )
					oModelGrid:LoadValue("C7_DESCRI"	, SC7->C7_DESCRI  )
					oModelGrid:LoadValue("C7_UM"		, SC7->C7_UM      )
					oModelGrid:LoadValue("C7_SEGUM"		, SC7->C7_SEGUM   )
					oModelGrid:LoadValue("C7_PRECO"		, SC7->C7_PRECO   )
					oModelGrid:LoadValue("X_DMOEDA"		, SC7->C7_MOEDA	  )

					if !empty(cC7JustFi)
						oModelGrid:LoadValue("C7_JUSTIFI"		, SC7->C7_JUSTIFI  )
					endif

					oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA ,"A2_NOME"))
					oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)

					If lMt094Cpc
						cCamposPE := ExecBlock("MT094CPC",.F.,.F.)
						If SC7->(DbSeek(xFilial("SC7")+ cNum + cItem)) .And. ValType(cCamposPE) == "C" .And. !Empty(cCamposPE)
							aCamposPE := Separa(cCamposPE,"|")
							For nX := 1 To Len(aCamposPE)
								If !Empty(aCamposPE[nX]) .And. Upper(SubStr(aCamposPE[nX], 1, 2)) == "C7"
									If GetSx3Cache(aCamposPE[nX], "X3_CONTEXT") == 'V' //caso seja virtual, carrega inicializador padrão
										oModelGrid:LoadValue(aCamposPE[nX],Padr(&(GetSx3Cache(aCamposPE[nX],"X3_RELACAO")),TamSX3(aCamposPE[nX])[1]))
									Else
										oModelGrid:LoadValue(aCamposPE[nX], SC7->(&(aCamposPE[nX])))
									Endif
								EndIf
							Next nX
						EndIf
					EndIf

					SCH->(dbSetOrder(2))
					If SCH->(dbSeek(xFilial("SCH")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("C7_QUANT"		, SC7->C7_QUANT	* (SCH->CH_PERC/100) )
						oModelGrid:LoadValue("C7_TOTAL"		, SC7->C7_TOTAL	* (SCH->CH_PERC/100) )
						oModelGrid:LoadValue("C7_QTSEGUM"	, SC7->C7_QTSEGUM	* (SCH->CH_PERC/100) )

						oModelGrid:LoadValue("C7_VALFRE"	, SC7->C7_VALFRE	* (SCH->CH_PERC/100) )
						oModelGrid:LoadValue("C7_DESPESA"	, SC7->C7_DESPESA	* (SCH->CH_PERC/100) )
						oModelGrid:LoadValue("C7_SEGURO"	, SC7->C7_SEGURO	* (SCH->CH_PERC/100) )
						oModelGrid:LoadValue("C7_VALEMB"	, SC7->C7_VALEMB	* (SCH->CH_PERC/100) )

						If oModelGrid:HasField("C7_VALIPI")
							oModelGrid:LoadValue("C7_VALIPI"	, SC7->C7_VALIPI	* (SCH->CH_PERC/100) )
						Endif

						If oModelGrid:HasField("C7_ICMSRET")
							oModelGrid:LoadValue("C7_ICMSRET"	, SC7->C7_ICMSRET	* (SCH->CH_PERC/100) )
						Endif

						cDocBkp:= cNum+cItem
					Else
						oModelGrid:LoadValue("C7_QUANT"		, SC7->C7_QUANT	)
						oModelGrid:LoadValue("C7_TOTAL"		, SC7->C7_TOTAL	)
						oModelGrid:LoadValue("C7_QTSEGUM"	, SC7->C7_QTSEGUM	)

						oModelGrid:LoadValue("C7_VALFRE"	, SC7->C7_VALFRE	)
						oModelGrid:LoadValue("C7_DESPESA"	, SC7->C7_DESPESA	)
						oModelGrid:LoadValue("C7_SEGURO"	, SC7->C7_SEGURO	)
						oModelGrid:LoadValue("C7_VALEMB"	, SC7->C7_VALEMB	)

						If oModelGrid:HasField("C7_VALIPI")
							oModelGrid:LoadValue("C7_VALIPI",SC7->C7_VALIPI)
						EndIf

						If oModelGrid:HasField("C7_ICMSRET")
							oModelGrid:LoadValue("C7_ICMSRET",SC7->C7_ICMSRET)
						EndIf

						cDocBkp:= cNum+cItem
					EndIf
					nLinha++
				Else
					SCH->(dbSetOrder(2))
					If SCH->(dbSeek(xFilial("SCH")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("C7_QUANT"		, oModelGrid:GetValue("C7_QUANT") 	 + ( SC7->C7_QUANT	*(SCH->CH_PERC/100) ) )
						oModelGrid:LoadValue("C7_TOTAL"		, oModelGrid:GetValue("C7_TOTAL") 	 + ( SC7->C7_TOTAL	*(SCH->CH_PERC/100) ) )
						oModelGrid:LoadValue("C7_QTSEGUM"	, oModelGrid:GetValue("C7_QTSEGUM") + ( SC7->C7_QTSEGUM	*(SCH->CH_PERC/100) ) )
						cDocBkp:= cNum+cItem
					EndIf
				EndIf

				If Len(aFiltroSC7) > 0
					For nI := 1 To Len(aFiltroSC7)
						if !(aFiltroSC7[nI,1] $ cCamposPE)
							oModelGrid:LoadValue(aFiltroSC7[nI,1],PadR(aFiltroSC7[nI,2],TamSx3(aFiltroSC7[nI,1])[1]))
						endif
					Next nI
				Endif

				If oModelGrid:HasField("C7_CODGRP")
					oModelGrid:LoadValue("C7_CODGRP", IniAuxCod(SC7->C7_PRODUTO,"C7_CODGRP") )
				EndIf
				If oModelGrid:HasField("C7_CODITE")
					oModelGrid:LoadValue("C7_CODITE", IniAuxCod(SC7->C7_PRODUTO,"C7_CODITE") )
				EndIf

			EndIf
			DBMTMP->(dbSkip())
		EndDo

	ElseIf SCR->CR_TIPO == 'SA'

		While !DBMTMP->(EOF())
			cNum	:= PADL(DBMTMP->DBM_NUM,nTamCPNum)
			cItem	:= AllTrim(DBMTMP-> DBM_ITEM)
			cItemRa:= AllTrim(DBMTMP-> DBM_ITEMRA)

			If SCP->(dbSeek(xFilial("SCP")+ cNum + cItem ) )
				If cDocBkp <> cNum + cItem
					If nLinha # 1
						oModelGrid:AddLine()
					EndIf
					oModelGrid:GoLine( nLinha )
					oModelGrid:LoadValue("CP_ITEM"		, SCP->CP_ITEM    )
					oModelGrid:LoadValue("CP_PRODUTO" 	, SCP->CP_PRODUTO )
					oModelGrid:LoadValue("CP_DESCRI"	, SCP->CP_DESCRI  )
					oModelGrid:LoadValue("CP_UM"		, SCP->CP_UM      )

					SGS->(dbSetOrder(1))
					If SGS->(dbSeek(xFilial("SGS")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("CP_QUANT"		, SCP->CP_QUANT	* (SGS->GS_PERC/100) )
						oModelGrid:LoadValue("CP_QTSEGUM"	, SCP->CP_QTSEGUM	* (SGS->GS_PERC/100) )
						cDocBkp:= cNum+cItem
					Else
						oModelGrid:LoadValue("CP_QUANT"		, SCP->CP_QUANT	)
						oModelGrid:LoadValue("CP_QTSEGUM"	, SCP->CP_QTSEGUM	)
						cDocBkp:= cNum+cItem
					EndIf
					nLinha++
				Else
					SGS->(dbSetOrder(1))
					If SGS->(dbSeek(xFilial("SGS")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("CP_QUANT"		, oModelGrid:GetValue("CP_QUANT") 	 + ( SCP->CP_QUANT	*(SGS->GS_PERC/100) ) )
						oModelGrid:LoadValue("CP_QTSEGUM"	, oModelGrid:GetValue("CP_QTSEGUM") + ( SCP->CP_QTSEGUM	*(SGS->GS_PERC/100) ) )
						cDocBkp:= cNum+cItem
					EndIf
				EndIf
			EndIf
			DBMTMP->(dbSkip())
		EndDo

	ElseIf SCR->CR_TIPO == 'SC' .And. lAlcSolCtb

		While !DBMTMP->(EOF())
			cNum	:= PADL(DBMTMP->DBM_NUM,nTamC1Num)
			cItem	:= AllTrim(DBMTMP-> DBM_ITEM)
			cItemRa:= AllTrim(DBMTMP-> DBM_ITEMRA)

			If SC1->(dbSeek(xFilial("SC1")+ cNum + cItem ) ) .AND. IIf(cIdOption == OP_VIW, .T., DBMTMP->DBM_APROV == "2")
				If cDocBkp <> cNum + cItem
					If nLinha # 1
						oModelGrid:AddLine()
					EndIf
					oModelGrid:GoLine( nLinha )
					oModelGrid:LoadValue("C1_ITEM"		, SC1->C1_ITEM    )
					oModelGrid:LoadValue("C1_PRODUTO" 	, SC1->C1_PRODUTO )
					oModelGrid:LoadValue("C1_DESCRI"	, SC1->C1_DESCRI  )
					oModelGrid:LoadValue("C1_UM"		, SC1->C1_UM      )
					oModelGrid:LoadValue("C1_SEGUM" 	, SC1->C1_SEGUM	  )
					oModelGrid:LoadValue("X_DMOEDA" 	, SC1->C1_MOEDA	  )

					SCX->(dbSetOrder(1))
					If SCX->(dbSeek(xFilial("SCX")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("C1_QUANT"		, SC1->C1_QUANT	* (SCX->CX_PERC/100) )
						oModelGrid:LoadValue("C1_QTSEGUM"	, SC1->C1_QTSEGUM	* (SCX->CX_PERC/100) )
						cDocBkp:= cNum+cItem
					Else
						oModelGrid:LoadValue("C1_QUANT"		, SC1->C1_QUANT	)
						oModelGrid:LoadValue("C1_QTSEGUM"	, SC1->C1_QTSEGUM	)
						cDocBkp:= cNum+cItem
					EndIf
					nLinha++
				Else
					SCX->(dbSetOrder(1))
					If SCX->(dbSeek(xFilial("SCX")+ cNum + cItem + cItemRa ) )
						oModelGrid:LoadValue("C1_QUANT"		, oModelGrid:GetValue("C1_QUANT") 	+ ( SC1->C1_QUANT	*(SCX->CX_PERC/100) ) )
						oModelGrid:LoadValue("C1_QTSEGUM"	, oModelGrid:GetValue("C1_QTSEGUM") + ( SC1->C1_QTSEGUM	*(SCX->CX_PERC/100) ) )
						cDocBkp:= cNum+cItem
					EndIf
				EndIf
			EndIf
			DBMTMP->(dbSkip())
		EndDo

	ElseIf SCR->CR_TIPO $ 'IC|IR'
		While !DBMTMP->(EOF())
			cItem	:= AllTrim(DBMTMP->DBM_ITEM)
			cItemRa:= DBMTMP->DBM_ITEMRA

			If SCR->CR_TIPO = 'IC'
				cNum	:= Left(AllTrim(DBMTMP->DBM_NUM),TAMSX3('CNB_CONTRA')[1])
				cRev	:= PadR(" ",TAMSX3('CNB_REVISA')[1])
				cPlan	:= SubStr(DBMTMP->DBM_NUM,TAMSX3('CNB_CONTRA')[1]+TAMSX3('CNB_REVISA')[1]+1,TAMSX3('CNB_NUMERO')[1])
				cItem	:= AllTrim(DBMTMP->DBM_ITEM)
				CNB->(dbSetOrder(3))
				lSeek	:= CNB->(dbSeek(xFilial("CNB")+cNum+cPlan+cItem))
				lComp	:= cDocBkp <> cNum+cPlan+cItem
			ElseIf SCR->CR_TIPO = 'IR'
				cNum	:= Left(AllTrim(DBMTMP-> DBM_NUM),Len(CNB->CNB_CONTRA)+Len(CNB->CNB_REVISA))
				cRev	:= ""
				cPlan	:= SubStr(DBMTMP->DBM_NUM,Len(CNB->CNB_CONTRA)+Len(CNB->CNB_REVISA)+1,Len(CNB->CNB_NUMERO))
				cItem	:= AllTrim(DBMTMP->DBM_ITEM)
				CNB->(dbSetOrder(1))
				lSeek := CNB->(dbSeek(xFilial("CNB")+cNum+cPlan+cItem))
				lComp	:= cDocBkp <> cNum+cPlan+cItem
			EndIf
			If lSeek
				If lComp
					If nLinha # 1
						oModelGrid:AddLine()
					Else
						CNA->(dbSeek(xFilial("CNA")+CNB->(CNB_CONTRA+CNB_REVISA+CNB_NUMERO)))
						If !Empty(CNA->CNA_FORNEC)
							oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+CNA->(CNA_FORNEC+CNA_LJFORN),"A2_NOME"))
						Else
							oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+CNA->(CNA_CLIENT+CNA_LOJACL),"A2_NOME"))
						EndIf
					EndIf
					oModelGrid:GoLine( nLinha )
					oModelGrid:LoadValue("CNB_ITEM"		, CNB->CNB_ITEM   )
					oModelGrid:LoadValue("CNB_PRODUT"  , CNB->CNB_PRODUT )
					oModelGrid:LoadValue("CNB_DESCRI"	, CNB->CNB_DESCRI )
					oModelGrid:LoadValue("CNB_VLUNIT"	, CNB->CNB_VLUNIT )

					CNZ->(dbSetOrder(1)) //- CNZ_FILIAL+CNZ_CONTRA+CNZ_REVISA+CNZ_CODPLA+CNZ_ITCONT+CNZ_ITEM
					If CNZ->(dbSeek(xFilial("CNB")+cNum+cRev+cPlan+cItem+cItemRa))
						oModelGrid:LoadValue("CNB_QUANT"	, CNB->CNB_QUANT	* (CNZ->CNZ_PERC/100))
						oModelGrid:LoadValue("CNB_VLTOT"	, CNB->CNB_VLTOT	* (CNZ->CNZ_PERC/100))
						//- Insere na grid valores do rateio do item CNB_CC|CNB_CONTA|CNB_ITEMCT|CNB_CLVL
						oModelGrid:LoadValue("CNB_CC"		, CNZ->CNZ_CC)
						oModelGrid:LoadValue("CNB_CONTA"	, CNZ->CNZ_CONTA)
						oModelGrid:LoadValue("CNB_ITEMCT"	, CNZ->CNZ_ITEMCT)
						oModelGrid:LoadValue("CNB_CLVL"		, CNZ->CNZ_CLVL)
					Else
						oModelGrid:LoadValue("CNB_QUANT"	, CNB->CNB_QUANT	)
						oModelGrid:LoadValue("CNB_VLTOT"	, CNB->CNB_VLTOT	)
						oModelGrid:LoadValue("CNB_CC"		, CNB->CNB_CC)
						oModelGrid:LoadValue("CNB_CONTA"	, CNB->CNB_CONTA)
						oModelGrid:LoadValue("CNB_ITEMCT"	, CNB->CNB_ITEMCT)
						oModelGrid:LoadValue("CNB_CLVL"		, CNB->CNB_CLVL)
					EndIf
					nLinha++
				Else
					CNZ->(dbSetOrder(1))
					If CNZ->(dbSeek(xFilial("CNZ")+cNum+cRev+cPlan+cItem+cItemRa))
						oModelGrid:LoadValue("CNB_QUANT"		, oModelGrid:GetValue("CNB_QUANT") 	 + ( CNB->CNB_QUANT	*(CNZ->CNZ_PERC/100) ) )
						oModelGrid:LoadValue("CNB_VLTOT"		, oModelGrid:GetValue("CNB_VLTOT") 	 + ( CNB->CNB_VLTOT	*(CNZ->CNZ_PERC/100) ) )
					EndIf
				EndIf
				cDocBkp:= cNum+cPlan+cItem
			EndIf
			DBMTMP->(dbSkip())
		EndDo

	ElseIf SCR->CR_TIPO $ 'IM'
		While !DBMTMP->(EOF())
			cItem	:= AllTrim(DBMTMP->DBM_ITEM)
			cItemRa:= AllTrim(DBMTMP->DBM_ITEMRA)
			cNum 	:= Left(AllTrim(DBMTMP->DBM_NUM),TAMSX3('CND_NUMMED')[1])
			cPlan	:= SubStr(DBMTMP->DBM_NUM,TAMSX3('CND_NUMMED')[1]+1,TAMSX3('CXN_NUMPLA')[1])
			cItem	:= AllTrim(DBMTMP->DBM_ITEM)

			//- CND_FILIAL+CND_NUMMED
			CND->(dbSetOrder(4))
			CND->(MsSeek(xFilial("CND")+cNum))

			cContra := CND->CND_CONTRA
			cRev	:= CnGetRevVg(cContra,CND->CND_FILCTR)

			//-CNE_FILIAL+CNE_CONTRA+CNE_REVISA+CNE_NUMERO+CNE_NUMMED+CNE_ITEM
			CNE->(dbSetOrder(1))
			lSeek := CNE->(MsSeek(xFilial("CND")+cContra+cRev+cPlan+cNum+cItem))
			lComp	:= cDocBkp <> cNum+cPlan+cItem+cItemRa

			If lSeek
				If lComp
					If nLinha # 1
						oModelGrid:AddLine()
					Else
						CXN->(dbSeek(xFilial("CXN")+CNE->(CNE_CONTRA+CNE_REVISA+CNE_NUMMED+CNE_NUMERO)))
						If !Empty(CXN->CXN_FORNEC)
							oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+CXN->(CXN_FORNEC+CXN_LJFORN),"A2_NOME"))
						Else
							oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,xFilial("SA2")+CXN->(CXN_CLIENT+CXN_LJCLI),"A2_NOME"))
						EndIf
					EndIf
					oModelGrid:GoLine( nLinha )

					oModelGrid:LoadValue("CNE_ITEM"		, CNE->CNE_ITEM   )
					oModelGrid:LoadValue("CNE_PRODUT"  , CNE->CNE_PRODUT )
					oModelGrid:LoadValue("CNE_VLUNIT"	, CNE->CNE_VLUNIT )

					CNZ->(dbSetOrder(5))//CNZ_FILIAL,CNZ_CONTRA,CNZ_REVISA,CNZ_NUMMED,CNZ_CODPLA,CNZ_ITCONT,CNZ_ITEM
					If CNZ->(dbSeek(xFilial("CNZ")+CNE->(CNE_CONTRA+CNE_REVISA+CNE_NUMMED+CNE_NUMERO)+cItem+cItemRa))
							oModelGrid:LoadValue("CNE_QUANT", CNE->CNE_QUANT	* (CNZ->CNZ_PERC/100))
							oModelGrid:LoadValue("CNE_VLTOT", CNE->CNE_VLTOT	* (CNZ->CNZ_PERC/100))
					Else
						oModelGrid:LoadValue("CNE_QUANT", CNE->CNE_QUANT	)
						oModelGrid:LoadValue("CNE_VLTOT", CNE->CNE_VLTOT	)
					EndIf

					//- Insere na grid valores do rateio do item CNE_CC|CNE_CONTA|CNE_ITEMCT|CNE_CLVL
					oModelGrid:LoadValue("CNE_CC"     , CNE->CNE_CC)
					oModelGrid:LoadValue("CNE_CONTA"  , CNE->CNE_CONTA)
					oModelGrid:LoadValue("CNE_ITEMCT" , CNE->CNE_ITEMCT)
					oModelGrid:LoadValue("CNE_CLVL"   , CNE->CNE_CLVL)
					nLinha++
					Else
					CNZ->(dbSetOrder(2))
					If CNZ->(dbSeek(xFilial("CNZ")+CNE->(CNE_CONTRA+CNE_REVISA+CNE_NUMMED)+cItem+cItemRa))
						oModelGrid:LoadValue("CNE_QUANT", oModelGrid:GetValue("CNE_QUANT") + (CNE->CNE_QUANT * (CNZ->CNZ_PERC/100) ) )
						oModelGrid:LoadValue("CNE_VLTOT", oModelGrid:GetValue("CNE_VLTOT") + (CNE->CNE_VLTOT * (CNZ->CNZ_PERC/100) ) )
					Else
						CNZ->(dbSetOrder(1))
						If CNZ->(dbSeek(xFilial("CNZ")+CNE->(CNE_CONTRA+CNE_REVISA+CNE_NUMERO)+cItem+cItemRa))
							oModelGrid:LoadValue("CNE_QUANT", oModelGrid:GetValue("CNE_QUANT") + (CNE->CNE_QUANT * (CNZ->CNZ_PERC/100) ) )
							oModelGrid:LoadValue("CNE_VLTOT", oModelGrid:GetValue("CNE_VLTOT") + (CNE->CNE_VLTOT * (CNZ->CNZ_PERC/100) ) )
						EndIf
					EndIf
				EndIf
				cDocBkp:= cNum+cItem+cItemRa
			EndIf
			DBMTMP->(dbSkip())
		EndDo

	ElseIf SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro

		If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
			If OGXUtlOrig() .AND. FindFunction("OGX701AALC")

				//retorna campos pesquisado para atribuir valores
				aFieldAgro := AGRXCOM11(SCR->CR_NUM, SCR->CR_TIPO, SCR->(RECNO()) )

				For nI := 1 To Len(aFieldAgro)
					oFieldSCR:LoadValue(aFieldAgro[nI][1],aFieldAgro[nI][2])
				Next
			EndIf
		EndIf

	ElseIf SCR->CR_TIPO $ 'PV|DV'
		If SC5->(MsSeek(FwxFilial("SC5")+AllTrim(SCR->CR_NUM)))

			If !(SC5->C5_TIPO $ "D")
				oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA1",1,FWxFilial("SA1")+SC5->(C5_CLIENTE+C5_LOJACLI),"A1_NOME"))
			Else
				oFieldSCR:LoadValue("CR_FORNECE"  ,POSICIONE("SA2",1,FWxFilial("SA2")+SC5->(C5_CLIENTE+C5_LOJACLI),"A2_NOME"))
			EndIf

			oFieldSCR:LoadValue("CR_DTOTAL", nMoedaCalc)
		EndIf
	EndIf


	If SCR->CR_TIPO $ 'CT|RV|IC|IR' .And. ExistFunc('CNTXLFor')
		CNTXLFor( SCR->CR_NUM , oModel:GetModel('CNCDETAIL') )//Carrega as planilhas do contrato
	ElseIf SCR->CR_TIPO $ 'MD|IM' .And. ExistFunc('CNTXLForMd')
		CNTXLForMd( SCR->CR_NUM , SCR->CR_TIPO , oModel:GetModel('CNCDETAIL') )
	EndIf

	If SCR->CR_TIPO $ 'IP|SA|IC|IR|IM' .Or. (SCR->CR_TIPO == 'SC' .And. lAlcSolCtb)

		DBMTMP->(dbCloseArea())

		//--------------------------------------
		//		Configura permissao dos modelos
		//--------------------------------------
		oModelGrid:GoLine( 1 )
		oModelGrid:SetNoInsertLine( .T. )
		oModelGrid:SetNoDeleteLine( .T. )
	ElseIf SCR->CR_TIPO $ 'PC|AE'
		//--------------------------------------
		//		Configura permissao dos modelos
		//--------------------------------------
		oModelGrid:GoLine( 1 )
		oModelGrid:SetNoInsertLine( .T. )
		oModelGrid:SetNoDeleteLine( .T. )
	ElseIf SCR->CR_TIPO $ 'NF'
		SD1TMP->(dbCloseArea())
		//--------------------------------------
		//		Configura permissao dos modelos
		//--------------------------------------
		oModelGrid:GoLine( 1 )
		oModelGrid:SetNoInsertLine( .T. )
		oModelGrid:SetNoDeleteLine( .T. )
	Elseif SCR->CR_TIPO $ 'CP'
		SC3TMP->(dbCloseArea())
		//--------------------------------------
		//		Configura permissao dos modelos
		//--------------------------------------
		oModelGrid:GoLine( 1 )
		oModelGrid:SetNoInsertLine( .T. )
		oModelGrid:SetNoDeleteLine( .T. )
	EndIf

	If SCR->CR_TIPO $ 'RV'
		//-- Atalho para config. dos parametros
		//-- mv_par01 - Mostra Lancamentos: S/N
		//-- mv_par02 - Aglut Lancamentos:  S/N
		//-- mv_par03 - Lancamentos Online: S/N
		SetKey(VK_F12,{|| Pergunte("CNT100",.T.)})
		Pergunte("CNT100",.F.)
	EndIf

Return .T.

//--------------------------------------------------------------------
/*/{Protheus.doc} A094Commit()
Realiza gravacao manual dos campos de filtros e realiza processamento de calculos
@author Leonardo Quintania
@since 30/08/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094Commit(oModel)
	Local cIdOption	:= cOperID
	Local cChave	:= ""
	Local cNumDoc	:= ""
	Local aArea		:= SAK->(GetArea())

	Local lAprovou	:= .F.
	Local lRet		:= .T.
	Local lFluig		:= SuperGetMV("MV_APWFECM",.F.,"1") == "1" .And. !Empty(AllTrim(GetNewPar("MV_ECMURL",""))) .And. FWWFFluig()
	Local lAglFlg		:= SuperGetMV("MV_CNAGFLG",.F.,.F.)	//- Aglutinação de aprovações no Fluig

	Local nTamX3		:= 0
	Local nI			:= 0
	Local aRetAgro		:= {} // Documentos do modulo Agro
	Local oFieldSCR		:= oModel:GetModel("FieldSCR")
	Local lCnAlcFlg		:= ExistBlock("CnAlcFlg")	// Função Fluig (descontinuado)
	Local lMTSoliCAT	:= ExistBlock("MTSoliCAT")	// Função Fluig (descontinuado)
	Local lLowR033		:= GetRPORelease() < "12.1.033"
	Local lFCnAlcFlg	:= FindFunction("CnAlcFlg")	 .And. lLowR033
	Local lFMTSoliCAT	:= FindFunction("MTSoliCAT") .And. lLowR033
	Local lCommit		:= .T.
	Local lAlcSolCtb    := SuperGetMv("MV_APRSCEC",.F.,.F.)
	Local lRejeitado    := .F.
	Local lEncerra		:= .F.
	Local lGeraPC		:= .F.
	Local aAreaSCR		:= {}

	Private aFluigIR		:= {}
	Private lMsErroAuto 	:= .F.

	BEGIN TRANSACTION
		If FWFormCommit(oModel)
			Do Case
			Case SCR->CR_TIPO == "NF"
				cChave := xFilial("SF1")+Substr(SCR->CR_NUM,1,Len(SF1->F1_DOC+SF1->F1_SERIE+SF1->F1_FORNECE+SF1->F1_LOJA))
				dbSelectArea("SF1")
				dbSetOrder(1)
				MsSeek(cChave)

			Case SCR->CR_TIPO == "PC" .Or. SCR->CR_TIPO == "AE"
				cChave := xFilial("SC7")+Substr(SCR->CR_NUM,1,len(SC7->C7_NUM))
				dbSelectArea("SC7")
				dbSetOrder(1)
				MsSeek(cChave)

			Case SCR->CR_TIPO == "CP"
				cChave := xFilial("SC3")+Substr(SCR->CR_NUM,1,len(SC3->C3_NUM))
				dbSelectArea("SC3")
				dbSetOrder(1)
				MsSeek(cChave)
				cGrupo := SC3->C3_APROV

			Case SCR->CR_TIPO == "ST"
				cChave := xFilial("NNS")+Substr(SCR->CR_NUM,1,Len(NNS->NNS_COD))
				dbSelectArea("NNS")
				dbSetOrder(1)
				MsSeek(cChave)

			CASE SCR->CR_TIPO $ "RV|IR|CT|IC"
				cNumDoc := Substr(SCR->CR_NUM,1,TAMSX3('CN9_NUMERO')[1] + TAMSX3('CN9_REVISA')[1])
				cChave 	:= xFilial("CN9")+cNumDoc
				dbSelectArea("CN9")
				dbSetOrder(1)
				MsSeek(cChave)
				cGrupo := CN9->CN9_APROV

			Case SCR->CR_TIPO $ "MD|IM"
				cNumDoc	:= Substr(SCR->CR_NUM,1,TAMSX3('CND_NUMMED')[1])
				cChave := xFilial("CND")+cNumDoc

				If PosMdRevAt(cNumDoc)//Se posiciona na CND de acordo com a revisao atual
					cGrupo := CND->CND_APROV
				Endif

			Case SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro
				If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
					If OGXUtlOrig() .AND. FindFunction("OGX701AALC")

						aRetAgro := AGRXCOM2(SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()))

						cChave := aRetAgro[3]
						If !Empty(cChave)
							dbSelectArea(aRetAgro[1])
							dbSetOrder(aRetAgro[2])
							If MsSeek(cChave)
								AGRXCOM3( SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()), cIdOption)
							EndIf
						EndIf

					EndIf
				EndIf

			Case SCR->CR_TIPO $ "PV|DV"
				cChave := FwxFilial("SC5")+Substr(SCR->CR_NUM,1,len(SC5->C5_NUM))
				dbSelectArea("SC5")
				dbSetOrder(1)
				MsSeek(cChave)

			Otherwise
				If !Empty(aMTAlcDoc := MTGetAlcPE(SCR->CR_TIPO))
					dbSelectArea(aMTAlcDoc[2])
					dbSetOrder(aMTAlcDoc[3])
					MsSeek(xFilial(aMTAlcDoc[2])+Substr(SCR->CR_NUM,1,Len(&(aMTAlcDoc[4]))))
				EndIf
			EndCase
			If cIdOption == OP_LIB //Liberação
				If SCR->CR_TIPO $ "CT|IC|RV|IR|MD|IM"
					If SCR->CR_TIPO == "IM"
						lAprovou := AprovRejei(oModel, .T., SCR->CR_NIVEL)
					Else
						lAprovou := GCTAlcEnt(oModelCT,MODEL_OPERATION_UPDATE,4,SCR->CR_TIPO,SCR->CR_NUM,,)
					EndIf
					If lAprovou .AND. SCR->CR_TIPO $ "MD" .AND. MtGLastDBM(SCR->CR_TIPO,SCR->CR_NUM) .AND. SuperGetMV("MV_CNMDEAT",.F.,.F.)
						lEncerra := CN121Encerr(.T.)
					ElseIf (!lAprovou .And. SCR->CR_TIPO == "RV" .And. ValType(oModelCT) == "O")
						If GCTAlcErro(oModel)
							DisarmTransaction()
							lCommit := .F.
						EndIf
					EndIf
				Else
					If SCR->CR_TIPO == "SC" .And. lAlcSolCtb
						AprovRejei(oModel, .T., SCR->CR_NIVEL)
					Else
						//Id 835 - devido a um desposicionamento do Recno da SCR
						If SCR->CR_TIPO == "IP"
							aAreaSCR := SCR->(GetArea())
						EndIf
						A097ProcLib(SCR->(Recno()),2,,,,,dDataBase,oModelCT)
						If !(Empty(aAreaSCR))
							RestArea(aAreaSCR)
						EndIf
					EndIf
				EndIf
			ElseIf cIdOption == OP_REJ //Rejeição
				If SCR->CR_TIPO $ "CT|IC|RV|IR|MD|IM"
					If SCR->CR_TIPO == "IM"
						lRet := AprovRejei(oModel, .F., SCR->CR_NIVEL)
					Else
						lRet := CnRejDoc(SCR->CR_TIPO)
					EndIf
				Else
					If SCR->CR_TIPO == "SC" .And. lAlcSolCtb
						lRejeitado := AprovRejei(oModel, .F., SCR->CR_NIVEL)
					Else
						MaAlcDoc({SCR->CR_NUM,SCR->CR_TIPO,,SCR->CR_APROV,,SCR->CR_GRUPO,,,,dDataBase,FwFldGet("CR_OBS")}, dDataBase ,7,,,SCR->CR_ITGRP,,,,cChave)
						lRejeitado := .T.
					EndIf
				EndIf
			ElseIf cIdOption == OP_BLQ //Bloqueio
				A097ProcLib(SCR->(Recno()),6,,,,FwFldGet("CR_OBS"))
			Else
				SAK->(dbSetOrder(1))
				SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))

				SAL->(dbSetOrder(3))
				SAL->(MsSeek(xFilial("SAK")+SCR->CR_GRUPO+SCR->CR_APROV))

				cAprovS:= SAK->AK_APROSUP
				If Empty(cAprovS)
					cAprovS := SAL->AL_APROSUP
				Endif

				If cIdOption == OP_SUP  //Superior
					If SCR->CR_TIPO $ "CT|IC|RV|IR|MD|IM"
						lAprovou := GCTAlcEnt(oModelCT,MODEL_OPERATION_UPDATE,4,SCR->CR_TIPO,SCR->CR_NUM,,,,,,cAprovS)

						If lAprovou .AND. SCR->CR_TIPO $ "MD|IM" .AND. MtGLastDBM(SCR->CR_TIPO,SCR->CR_NUM) .AND. SuperGetMV("MV_CNMDEAT",.F.,.F.)
							lEncerra := CN121Encerr(.T.)
						ElseIf (!lAprovou .And. SCR->CR_TIPO == "RV" .And. ValType(oModelCT) == "O")
							If (oModelCT:HasErrorMessage() .And. AllTrim(oModelCT:GetErrorMessage()[5]) == "CNTA300PCO")//Caso falhe em decorrência do PCO, deve cancelar a transação.
								DisarmTransaction()
							EndIf
						EndIf
					Else
						A097ProcSup(SCR->(Recno()),2,SCR->CR_TOTAL,cAprovS,SCR->CR_GRUPO,SCR->CR_OBS,SCR->CR_APROV,SCR->CR_DATALIB)
					EndIf
				Else //Transferencia Superior
					if cOperId <> OP_VIW
						A097ProcTf(SCR->(Recno()),2,cAprovS,SCR->CR_OBS,SCR->CR_DATALIB)
					endif
				EndIf
			EndIf
		EndIf

		If SCR->CR_TIPO == "RV" .Or. SCR->CR_TIPO == "CT"
			U_F015TRILHA(lAprovou)	// 000680
		EndIf

		If SCR->CR_TIPO $ "IM" .Or. SCR->CR_TIPO == "SC" .And. lAlcSolCtb
			AjustaSCR(SCR->CR_NUM, SCR->CR_TIPO)
			If SCR->CR_TIPO $ "IM"
				AtuStCNE(Val(Substr(cIdOption, 3, 1)))
				lGeraPC := AtuStMedic(Val(Substr(cIdOption, 3, 1)), "A")
			Else
				AtuStSC1(Val(Substr(cIdOption, 3, 1)))
				CorrigeSC1(SCR->CR_NUM, SCR->CR_TIPO)
			EndIf
		EndIf

	END TRANSACTION

	//Movido para fora da transação para que a nova thread veja o registro atualizado
	If lGeraPC
		//Chamada GAP 209 - Encerramento de Medição e Criação de pedido em outra thread.
		U_F0120901(CND->(RecNo()))
	EndIf

	If lFluig .And. !lAprovou .And. SCR->CR_TIPO $ "RV|IR"
		nTamX3 := TamSX3('CN9_NUMERO')[1]+TamSX3('CN9_REVISA')[1]
		cAprTipRev := ""

		If SCR->(CR_TIPO) != "RV" //- Alçadas para RV (vindo de aprovação de IR)
			If lCnAlcFlg
				ExecBlock("CnAlcFlg", .F., .F., {Left(SCR->CR_NUM,nTamX3),,"RV"})
			Elseif lFCnAlcFlg
				CnAlcFlg(Left(SCR->CR_NUM,nTamX3),,"RV")
			Endif
		Else //- Alçadas para IR (vindo de aprovação de RV)
			If lAglFlg
				If lCnAlcFlg
					ExecBlock("CnAlcFlg", .F., .F., {Left(SCR->CR_NUM,nTamX3),,"IR"})
				Elseif lFCnAlcFlg
					CnAlcFlg(Left(SCR->CR_NUM,nTamX3),,"IR")
				Endif
			Else
				For nI := 1 To Len(aFluigIR)
					If lMTSoliCAT
						ExecBlock("MTSoliCAT", .F., .F., {"IR",aFluigIR[nI],"CN9","CR_NUM"})
					Elseif lFMTSoliCAT
						MTSoliCAT("IR",aFluigIR[nI],"CN9","CR_NUM")
					Endif
				Next nI
			EndIf
		Endif
	EndIf

	RestArea(aArea)

	PcoFinLan("000055")

	/*/Ponto de Entrada que contém os dados do documento para customizações diversas
	dos usuários /*/
	If ExistBlock("MT094END")
		ExecBlock("MT094END",.F.,.F.,{(oFieldSCR:GetValue("CR_NUM")),(oFieldSCR:GetValue("CR_TIPO")),Val(Substr(cIdOption,3,1)),(oFieldSCR:GetValue("CR_FILIAL")),aItensMark})
	EndIf

	//Reset da variável static
	FwFreeArray(aItensMark)
	aItensMark := {}

Return lCommit

//--------------------------------------------------------------------
/*/{Protheus.doc} A094TudoOk()
Efetua validações da aprovação
@author Leonardo Quintania
@since 30/08/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094TudoOk(oModel)
	Local lRet 			:= .T.
	Local cIdOption		:= cOperID
	Local aAglutFlg		:= {}
	Local aSaldo 		:= {}
	Local nSaldo 		:= 0
	Local oFieldSAK 	:= oModel:GetModel("FieldSAK")
	Local dDataBloq	  	:= GetNewPar("MV_ATFBLQM",CTOD("")) //Data de Bloqueio da Movimentação - MV_ATFBLQM
	Local lNfLimAl	  	:= SuperGetMV ("MV_NFLIMAL", .F.,.F.)
	Local nMoedaCalc  	:= 0
	Local lCnVerAgFlg	:= ExistBlock('CnVerAgFlg')   // funcão descontinuada (Fluig)
	Local lCnClrAgFlg	:= ExistBlock('CnClrAgFlg')   // funcão descontinuada (Fluig)
	Local lLowR033		:= GetRPORelease() < "12.1.033"
	Local lFCnVerAgFlg	:= FindFunction('CnVerAgFlg') .And. lLowR033
	Local lFCnClrAgFlg	:= FindFunction('CnClrAgFlg') .And. lLowR033
	Local cContra		:= ""

	If SCR->CR_TIPO $ "PC|SC|IP|AE|A1|A2|MD|IM|CT|IC|RV|IR|CP|SA|NF|PV|DV"
		SAK->(dbSetOrder(1))
		If cIdOption == OP_SUP //Operação de aprovação pelo superior
			SAK->(MsSeek(xFilial("SAK")+SAK->AK_COD))
		Else
			SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))
		EndIf

		dbSelectArea("SCS")
		SCS->(dbSetOrder(2))
		aSaldo 		:= Iif(cIdOption == OP_SUP,MaSalAlc(SAK->AK_COD,dDataBase,.T.),MaSalAlc(SCR->CR_APROV,dDataBase,.T.))
		nSaldo 		:= aSaldo[1]

		SAL->(dbSetOrder(3))
		SAL->(MsSeek(xFilial("SAL")+SCR->(CR_GRUPO+CR_APROV)))

		nMoedaCalc := IIF(SCR->CR_TOTAL > 0, xMoeda(SCR->CR_TOTAL,SCR->CR_MOEDA,aSaldo[2],SCR->CR_EMISSAO,TamSX3('CR_TOTAL')[2],SCR->CR_TXMOEDA), ;
			xMoeda(IIF(lNfLimAl,SF1->F1_VALBRUT,0),SCR->CR_MOEDA,aSaldo[2],SCR->CR_EMISSAO,TamSX3('CR_TOTAL')[2],SCR->CR_TXMOEDA))

		If (nSaldo < nMoedaCalc .Or. oFieldSAK:GetValue("AK_SLDCALC") < 0) .AND. SAL->AL_LIBAPR <> "V" .And. cIdOption <> OP_TRA .And. cIdOption <> OP_REJ .And. cIdOption <> OP_BLQ
			lRet	:= .F.
			Help("",1,"SLDAPROV",,"O aprovador selecionado não possui saldo suficiente para realizar esta aprovação.",1,0)
		EndIf
	EndIf

	If SCR->CR_TIPO == "RV" .And. lRet
		cContra := Left(SCR->CR_NUM, Len(CN9->CN9_NUMERO) )

		If CN9->(MsSeek(xFilial("CN9")+ cContra + CnGetRevAt(cContra)  )) //Posiciona no contrato da aprovação
			//--Popula model da tela de contrato para ser feito validações da aprovação do contrato.
			oModelCT := FWLoadModel(If(CN9->CN9_ESPCTR == "1","CNTA300","CNTA301"))
			oModelCT:SetOperation(MODEL_OPERATION_UPDATE)

			A300SATpRv(Cn300RetSt("TIPREV"))
			oModelCT:Activate()

			If lRet:= cn300VlCau()
				CN0->(MsSeek(xFilial("CN0")+CN9->CN9_TIPREV))
				If lRet .And. CN0->CN0_TIPO == "5" //DEF_REV_PARAL - Paralisação
					lRet := CN100Doc(CN9->(Recno()),{"06","09"},.F.) //DEF_SPARA "06" //Paralisado || DEF_SREVS "09" //Revisao
				Else
					lRet := CN100Doc(CN9->(Recno()),{"09"},.F.) //DEF_SREVS "09" //Revisao
				EndIf
			EndIf
			//--Gera Base Instalada e Ordem de Servico³
			If lRet .And. SuperGetMv("MV_CNINTFS",.F.,.F.) .And. CN9->CN9_ESPCTR == '2'
				lRet := CN100BIns(CN9->CN9_NUMERO,CN9->CN9_REVISA,CN9->CN9_DTASSI)
			EndIf
		EndIf

	ElseIf SCR->CR_TIPO == "CT" .And. lRet
		//Verifica se existe bloqueio contábil
		If lRet := CtbValiDt(Nil, dDataBase,/*.T.*/ ,Nil ,Nil ,{"COM002"}/*,"Data de apuração bloqueada pelo calendário contábil."*/)
			If!Empty(dDataBloq) .AND. ( dDataBase <= dDataBloq)
				//Help(" ",1,"AF012ABLQM",,"Processo bloqueado pelo Calendário Contábil nesta data ou período. Caso possível altere a data de referência do processo ou contate o responsável pelo Módulo Contábil.",1,0) //"Processo bloqueado pelo Calendário Contábil nesta data ou período. Caso possível altere a data de referência do processo ou contate o responsável pelo Módulo Contábil."
				Help(" ",1,"ATFCTBBLQ") //P: Processo bloqueado pelo Calendário Contábil ou parâmetro de bloqueio nesta data ou período. S: Caso possível altere a data de referência do processo, verifique o parâmetro ou contate o responsável pelo Módulo Contábil.)
				lRet := .F.
			End
		EndIf
	EndIf

	If lRet .And. SCR->CR_TIPO $ "CT|IC|RV|IR" .AND. SuperGetMv("MV_CNAGFLG",.F.,.F.)
		If lCnVerAgFlg
			aAglutFlg := ExecBlock("CnVerAgFlg", .F., .F., {SCR->CR_TIPO,SCR->CR_NUM,SCR->CR_FLUIG})
		Elseif lFCnVerAgFlg
			aAglutFlg := CnVerAgFlg(SCR->CR_TIPO,SCR->CR_NUM,SCR->CR_FLUIG)
		Endif

		If aAglutFlg[1]
			DO 	CASE
			CASE cIdOption == OP_LIB	//- "Liberar"
				cOption := OemToANSI("Liberar")

			CASE cIdOption == OP_REJ	//- "Rejeitar"
				cOption := OemToANSI("Rejeitar")

			CASE cIdOption == OP_BLQ	//- "Bloquear"
				cOption := OemToANSI("Bloquear")

			CASE cIdOption == OP_SUP //- "Aprovar pelo superior"
				cOption := OemToANSI("Aprovar pelo superior")

			CASE cIdOption == OP_TRA //- "Transferir para superior"
				cOption := OemToANSI("Transferir para superior")
			ENDCASE

			lRet := MSGYESNO("Esta alçada faz parte de uma solicitação unificada no FLUIG. Para"+" "+cOption+" "+"utilizando o PROTHEUs, será cancelado a solicitação"+" "+aAglutFlg[2]+" "+"do FLUIG e as alçadas vinculadas deverão ser tratadas pelo PROTHEUS."+CRLF+"Deseja continuar ?","Solicitação unificada FLUIG")

			If lRet .And. ;
					(lCnClrAgFlg .And. !ExecBlock("CnClrAgFlg", .F., .F., {SCR->CR_FLUIG})) ;
					.Or. (!lCnClrAgFlg .And. lFCnClrAgFlg .And. !CnClrAgFlg(SCR->CR_FLUIG))
				lRet := .F.
				Help("",1,"A094AGFLG")
			EndIf
		EndIf
	EndIf

	IF lRet .and. SCR->CR_TIPO $ "SC" .and. !IsInCallStack("MATA110")
		If SC1->(RLock())  .OR. SC1->(eof())
			SC1->(DBRUnlock())
		Else
			Help("",1,"VLDLOCK-SC1",,"O Documento de número: "+Alltrim(SC1->C1_NUM)+". "+ " Está sendo alterado por outro usuário",1,0) // "O Documento de número: "   " Está sendo alterado por outro usuário"
			lRet := .F.
		Endif
	Endif

	If lRet .and. SCR->CR_TIPO $ "PC|AE|IP" .and. !IsInCallStack("MATA120")
		If SC7->(RLock())  .OR. SC7->(eof())
			SC7->(DBRUnlock())
		Else
			Help("",1,"VLDLOCK-SC7",,"O Documento de número: "+Alltrim(SC7->C7_NUM)+". "+ " Está sendo alterado por outro usuário",1,0) // "O Documento de número: "   " Está sendo alterado por outro usuário"
			lRet := .F.
		Endif
	Endif

	// Validacoes bloqueio orcamentario
	If lRet .And. SCR->CR_TIPO $ "PC|IP|CP|AE|NF|SC" .And. cOperID == OP_LIB
		If !(lRet := A094PcoLan())
			Help("",1,"PCOVLDLAN",,"Saldo orçamentário insuficiente para aprovação do documento.",1,0) // "Saldo orçamentário insuficiente para aprovação do documento."
		EndIf
	EndIf

Return lRet
//--------------------------------------------------------------------
/*/{Protheus.doc} A094VldSup()
Efetua validação quando superior mostrando tela de senha do superior
@author Leonardo Quintania
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094VldSup(cTpCad)
	Local lRet			:= .T.
	Local cAprovS		:= ""
	Local cOriAprov		:= ""
	Local aAreaAK		:= SAK->(GetArea())
	Local aAreaAL		:= SAL->(GetArea())

	If cTpCad == "AK"
		SAK->(dbSetOrder(1))
		SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))

		cAprovS:= SAK->AK_APROSUP

		SAK->(dbSetOrder(1))
		SAK->(MsSeek(xFilial("SAK")+cAprovS))
		cOriAprov := SAK->AK_USER
		lRet := A097Pass(cOriAprov)
	Elseif cTpCad == "AL"
		SAL->(dbSetOrder(3))
		SAL->(MsSeek(xFilial("SAL")+SCR->(CR_GRUPO+CR_APROV)))

		cAprovS:= SAL->AL_APROSUP

		SAK->(dbSetOrder(1))
		SAK->(MsSeek(xFilial("SAK")+cAprovS))
		cOriAprov := SAK->AK_USER
		lRet := A097Pass(cOriAprov)
	Endif

	RestArea(aAreaAK)
	RestArea(aAreaAL)

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A094VlMod()
Efetua validação do modelo de dados
@author Leonardo Quintania
@since 28/08/2013
@version 1.0
@return lRet
/*/
//--------------------------------------------------------------------
Static Function A094VlMod(oModel)
	Local lRet 		:= .T.
	Local ca094User := RetCodUsr()
	Local cDocAprv	:= SuperGetMV("MV_DOCAPRV", .T., "")
	Local lDocVld	:= .F.

	lDocVld := SCR->CR_TIPO $ cDocAprv

	If cOperId <> OP_VIW
		If !Empty(SCR->CR_DATALIB) .And. SCR->CR_STATUS $ "03#05#07"
			Help(" ",1,"A097LIB")  //Este documento já foi liberado.#### Escolha outro item que não foi liberado.
			lRet := .F.
		ElseIf SCR->CR_STATUS $ "01"
			Help(" ",1,"A097BLQ") // Esta operação não poderá ser realizada pois este registro se encontra bloqueado pelo sistema
			lRet := .F.
		ElseIf SCR->CR_STATUS $ "06"
			Help(" ",1,"A094REJ") // Esta operação não poderá ser realizada pois este registro se encontra rejeitado pelo sistema
			lRet := .F.
		ElseIf AllTrim(SCR->CR_USER) != AllTrim(ca094User)
			Help(" ",1,"A094USR",,"Esta operação não poderá ser realizada pois o usuário aprovador não confere com o registro selecionado.",3,0,,,,,,{"Selecione o registro correspondente ao","usuário aprovador"}) // "Esta operação não poderá ser realizada pois o usuário aprovador não confere com o registro selecionado." // "Selecione o registro correspondente ao" // "usuário aprovador"
			lRet := .F.
		Elseif !lDocVld .And. (SCR->CR_EMISSAO > dDataBase)
			Help("",1,"DTEMISSUP",,"A data de emissão do documento é superior a DataBase do Sistema.",1,0) // "A data de emissão do documento é superior a DataBase do Sistema."
			lRet := .F.
		EndIf
	EndIf

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A094VldEst()
Verifica se o registro pode ser estornado ou não.
@author Leonardo Quintania
@since 30/08/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094VldEst()
Local cIdOption := OP_EST
Local lRet	:= .T.

If SCR->CR_STATUS $ "02,06"
	Help(" ",1,"A097NOESTOR")  //Não é possivel estornar o documento selecionado.
	lRet := .F.
ElseIf SCR->CR_STATUS $ "04"
	Help(" ",1,"A097BLQ") // Esta operação não poderá ser realizada pois este registro se encontra bloqueado pelo sistema
	lRet := .F.
ElseIf SCR->CR_TIPO $ "CT|IC|RV|IR|MD|IM"
	lRet := GCTEstApr()
ElseIf SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro
	If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
		If OGXUtlOrig() .AND. FindFunction("OGX701AALC")
			lRet := AGRXCOM5(SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()))
		EndIf
	EndIf
Else
	/*/Ponto de Entrada que contém os dados do documento para customizações diversas
	dos usuários /*/
	If ExistBlock("MT094END")
		ExecBlock("MT094END",.F.,.F.,{SCR->CR_NUM,SCR->CR_TIPO,Val(Substr(cIdOption,3,1)),SCR->CR_FILIAL})
	EndIf

	A097Estorna()
EndIf

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A094Bloqu()
Efetua o bloqueio do para os demais usuarios
@author Leonardo Quintania
@since 30/08/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094Bloqu()
Local lMtalCper As Logical
Local aTpCper 	As Array
Local cTpAlcPer As Character

lMtalCper 	:= ExistBlock("MTALCPER")
aTpCper 	:= {}
cTpAlcPer 	:= ""

cOperID:= OP_BLQ

if lMtalCper
	aTpCper := Execblock("MTALCPER",.F.,.F.)

	If ValType(aTpCper) == "A" .And. Len(aTpCper) > 0
		cTpAlcPer := aTpCper[1][1]
	endif
endif

If SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro
	If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
		If OGXUtlOrig() .AND. FindFunction("OGX701AALC")
			AGRXCOM6(SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()))
		EndIf
	EndIf

ElseIf !(SCR->CR_TIPO $ 'SA|ST|SC|PC|IP|CT|IC|RV|IR|MD|IM|AE|CP|PV|DV') .And. SCR->CR_TIPO != cTpAlcPer
	Help("",1,"A094TIPO",,"A ação 'Rejeitar' não está disponível para documentos do tipo "+SCR->CR_TIPO,1,0) //A ação "Rejeitar" não está disponível para documentos do tipo #1.

ElseIf SCR->CR_STATUS $ "02"
	FWExecView ("Bloqueio", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , /*cOperatId*/ ,/*cToolBar*/,/*oModelAct*/)//"Bloqueio"

Else
	Help(" ",1,"A097BLOQ")  //Não é possivel bloquear o documento selecionado.
EndIf

FwFreeArray(aTpCper)

Return

//--------------------------------------------------------------------
/*/{Protheus.doc} A94ExSuper()
Executa ExecView do MATA094 porque houve a necessidade de validar a chamada quando executava o botão de superior
@author Leonardo Quintania
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A94ExSuper()
Local lRet := .T.

cOperID:= OP_SUP

SAK->(dbSetOrder(1))
SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))
If Empty(SAK->AK_APROSUP)
	DbSelectArea("SAL")
	SAL->(DbSetOrder(3))
	SAL->(DbSeek(xFilial("SAL")+SCR->CR_GRUPO+SCR->CR_APROV))
	If Empty(SAL->AL_APROSUP)
		Help(" ",1,"A097APSUP") //Para utilizar esta opção, o Aprovador deve ter um Aprovador Superior cadastrado.
		lRet := .F.
	Else
		FWExecView ("Aprovar pelo superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},{ || A094VldSup("AL") } ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , /*cOperatId*/ ,/*cToolBar*/,/*oModelAct*/)//"Aprovar pelo superior"
	Endif
Else
	FWExecView ("Aprovar pelo superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},{ || A094VldSup("AK") } ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , /*cOperatId*/ ,/*cToolBar*/,/*oModelAct*/)//"Aprovar pelo superior"
EndIf

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A94ExTrans()
Executa ExecView do MATA094 para o botão Transferencia de superior
@author Leonardo Quintania
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A94ExTrans()
Local lRet := .T.

cOperID:= OP_TRA

SAK->(dbSetOrder(1))
SAK->(MsSeek(xFilial("SAK")+SCR->CR_APROV))
If Empty(SAK->AK_APROSUP)
	DbSelectArea("SAL")
	SAL->(DbSetOrder(3))
	SAL->(DbSeek(xFilial("SAL")+SCR->CR_GRUPO+SCR->CR_APROV))
	If Empty(SAL->AL_APROSUP)
		Help(" ",1,"A097APSUP") //Para utilizar esta opção, o Aprovador deve ter um Aprovador Superior cadastrado.
		lRet := .F.
	Else
		FWExecView ("Transferir para superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ ,/*cOperatId*/,/*cToolBar*/,/*oModelAct*/)//"Transferir para superior
	Endif
Else
	FWExecView ("Transferir para superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ ,/*cOperatId*/,/*cToolBar*/,/*oModelAct*/)//"Transferir para superior
EndIf

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A94ExLiber()
Executa ExecView do MATA094 para o botão Liberação
@author Leonardo Quintania
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A94ExLiber()
	Local lRet        := .T.
	Local cDocAprv	  := SuperGetMV("MV_DOCAPRV", .T., "")
	Local lDocVld	  := .F.

	lDocVld := SCR->CR_TIPO $ cDocAprv

	If ExistBlock("MT094LOK")
		lRet := ExecBlock("MT094LOK",.F.,.F.)
		If ValType(lRet) # 'L'
			lRet := .T.
		Endif
	EndIf

	If !lDocVld .And. (SCR->CR_EMISSAO > dDataBase)
		lRet := .F.
		Help("",1,"DTEMISSUP",,"A data de emissão do documento é superior a DataBase do Sistema.",1,0) // "A data de emissão do documento é superior a DataBase do Sistema."
	EndIf

	If lRet
		If SCR->CR_TIPO == 'SC'
			PcoIniLan("000058")
		Else
			PcoIniLan("000055")
		Endif

		cOperID:= OP_LIB

		FWExecView ("Superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , /*cOperatId*/ ,/*cToolBar*/,/*oModelAct*/)//"Superior"

		If SCR->CR_TIPO == 'SC'
			PcoFreeBlq("000058")
		Else
			PcoFreeBlq("000055")
		Endif
	Endif
Return lRet
//--------------------------------------------------------------------
/*/{Protheus.doc} A094Rejeita()
Rejeita a solicitação de transferência.
@author Raphael Augustos
@since 17/03/2014
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094Rejeita()
Local lRet 		As Logical
Local lMtalCper As Logical
Local aTpCper 	As Array
Local cTpAlcPer As Character

lRet := .T.
lMtalCper 	:= ExistBlock("MTALCPER")
aTpCper 	:= {}
cTpAlcPer 	:= ""


cOperID := OP_REJ
lRet := A097LibVal("MATA094")

if lRet .And. lMtalCper
	aTpCper := Execblock("MTALCPER",.F.,.F.)

	If ValType(aTpCper) == "A" .And. Len(aTpCper) > 0
		cTpAlcPer := aTpCper[1][1]
	endif
endif


If lRet .And. SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro
	If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr
		If OGXUtlOrig() .AND. FindFunction("OGX701AALC")
			lRet := AGRXCOM7(SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()))
		EndIf
	EndIf
ElseIf lRet .And. !(SCR->CR_TIPO $ 'SA|ST|SC|PC|IP|CT|IC|RV|IR|MD|IM|AE|CP|PV|DV') .And. SCR->CR_TIPO != cTpAlcPer
	lRet := .F.
	Help("",1,"A094TIPO",,I18N("A ação 'Rejeitar' não está disponível para documentos do tipo ",{SCR->CR_TIPO}),1,0) //A ação "Rejeitar" não está disponível para documentos do tipo #1.
EndIf

If lRet
	FWExecView ("Superior", "MATA094", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , "004",/*cToolBar*/,/*oModelAct*/)//"Superior"
EndIf

FwFreeArray(aTpCper)

Return

//--------------------------------------------------------------------
/*/{Protheus.doc} A94Visual()
Executa ExecView do MATA094 porque houve a necessidade de validar a chamada quando executava o botão de visualizacao
@author Andre Anjos
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A94Visual()
Local lRet := .T.

cOperID:= OP_VIW

FWExecView ("Visualizar", "MATA094", MODEL_OPERATION_UPDATE) //"Visualizar"

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} A094PcoLan()
Validacoes de bloqueio orcamentario.
@author Carlos Capeli
@since 28/12/2016
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094PcoLan()

	Local aArea    := GetArea()
	Local aAreaSC7 := SC7->(GetArea())
	Local aAreaSC1   := SC1->(GetArea())
	Local aAreaDBM   := DBM->(GetArea())
	Local aAreaSCH   := SCH->(GetArea())
	Local ca094User:= RetCodUsr()
	Local cName    := ""
	Local lA097PCO := ExistBlock("A097PCO")
	Local lLanPCO  := .T.	//-- Podera ser modificada pelo PE A097PCO
	Local lVldPCO  := .T.	//-- verifica se ja foi feito o lancamento no pco
	Local lRet     := .T.
	Local lPosCrTipo := SCR->(FieldPos("CR_TIPCOM")) > 0
	Local nTamSolic  := TAMSX3("CX_SOLICIT")[1]
	Local nTamItem   := TAMSX3("CX_ITEMSOL")[1]

	If lA097PCO
		cName   := UsrRetName(ca094User)
		lLanPCO := ExecBlock("A097PCO",.F.,.F.,{SC7->C7_NUM,cName,lLanPCO})
	EndIf

	IF SCR->CR_TIPO == "PC" .Or. SCR->CR_TIPO == "AE" .Or. SCR->CR_TIPO == "IP"
		lVldPCO := !A094VrfLan(SC7->C7_FILIAL,SC7->C7_NUM,SCR->CR_TIPO,SCR->CR_GRUPO,SCR->CR_ITGRP,If(lPosCrTipo,SCR->CR_TIPCOM,""))
	ElseIf	SCR->CR_TIPO == "SC"
		dbSelectArea("SC1")
		DbSetOrder(1)
		If DbSeek(xFilial("SC1")+Substr(SCR->CR_NUM,1,len(SC1->C1_NUM)))
			lVldPCO := !A094VrfLan(SC1->C1_FILIAL,SC1->C1_NUM,SCR->CR_TIPO,SCR->CR_GRUPO,SCR->CR_ITGRP,If(lPosCrTipo,SCR->CR_TIPCOM,""))
		EndIf
	ENDIF

	If lLanPCO .and. lVldPCO

		If SCR->CR_TIPO == "PC" .Or. SCR->CR_TIPO == "AE" .Or. SCR->CR_TIPO == "IP"
			dbSelectArea("SC7")
			DbSetOrder(1)
			DbSeek(xFilial("SC7")+Substr(SCR->CR_NUM,1,len(SC7->C7_NUM)))
		EndIf
		If	SCR->CR_TIPO == "SC"
			lRet := PcoVldLan('000058','02','MATA097')

			DbSelectArea("DBM")
			DBM->(DbSetOrder(1)) //DBM_FILIAL+DBM_TIPO+DBM_NUM+DBM_GRUPO+DBM_ITGRP+DBM_USER+DBM_USEROR
			DBM->(DBSeek(XFilial("DBM")+SCR->(CR_TIPO+CR_NUM+CR_GRUPO+CR_ITGRP)))

			While lRet .And. !DBM->(Eof()) .And. DBM->(DBM_FILIAL+DBM_TIPO+DBM_NUM+DBM_GRUPO+DBM_ITGRP) == SCR->(CR_FILIAL+CR_TIPO+CR_NUM+CR_GRUPO+CR_ITGRP)

				If DBM->(DBM_USAPRO+DBM_USER+If(lPosCrTipo,DBM_TIPCOM,"")) == SCR->(CR_APROV+CR_USER+If(lPosCrTipo,CR_TIPCOM,""))
					DbSelectArea("SC1")
					SC1->(DbSetOrder(1)) //C1_FILIAL+C1_NUM+C1_ITEM+C1_ITEMGRD

					If SC1->(DbSeek(xFilial("SC1")+Substr(SCR->CR_NUM,1,len(SC1->C1_NUM))+DBM->DBM_ITEM))
						lRet := PcoVldLan("000058","01","MATA097")
					EndIf
				EndIf

				DbSelectArea("SCX")
				SCX->(DbSetOrder(1))
				SCX->(DBSeek(DBM->(DBM_FILIAL + PadR(DBM->DBM_NUM,nTamSolic) + PadR(DBM->DBM_ITEM,nTamItem))))

				While lRet .And. !SCX->(Eof()) .And. DBM->(DBM_FILIAL + PadR(DBM->DBM_NUM,nTamSolic) + PadR(DBM->DBM_ITEM,nTamItem)) == SCX->(CX_FILIAL + CX_SOLICIT + CX_ITEMSOL)

					lRet := PcoVldLan("000058","03","MATA097")

					SCX->(DBSkip())
				EndDo

				DBM->(DBSkip())
			EndDo

		Else
			If  lRet := PcoVldLan('000055','02','MATA097')
				If SCR->CR_TIPO == "NF"
					dbSelectArea("SF1")

				ElseIf SCR->CR_TIPO == "PC" .Or. SCR->CR_TIPO == "AE"
					While lRet .And. !Eof() .And. SC7->C7_FILIAL+Substr(SC7->C7_NUM,1,len(SC7->C7_NUM)) == xFilial("SC7")+Substr(SCR->CR_NUM,1,len(SC7->C7_NUM))
						lRet := PcoVldLan("000055","01","MATA097")
						dbSelectArea("SC7")
						dbSkip()
					EndDo

				ElseIf SCR->CR_TIPO == "IP"

					DbSelectArea("DBM")
					DBM->(DbSetOrder(1)) //DBM_FILIAL+DBM_TIPO+DBM_NUM+DBM_GRUPO+DBM_ITGRP+DBM_USER+DBM_USEROR
					DBM->(DBSeek(XFilial("DBM")+SCR->(CR_TIPO+CR_NUM+CR_GRUPO+CR_ITGRP)))

					While lRet .And. !DBM->(Eof()) .And. DBM->(DBM_FILIAL+DBM_TIPO+DBM_NUM+DBM_GRUPO+DBM_ITGRP) == SCR->(CR_FILIAL+CR_TIPO+CR_NUM+CR_GRUPO+CR_ITGRP)

						If DBM->(DBM_USAPRO+DBM_USER+If(lPosCrTipo,DBM_TIPCOM,"")) == SCR->(CR_APROV+CR_USER+If(lPosCrTipo,CR_TIPCOM,""))
							DbSelectArea("SC7")
							SC7->(DbSetOrder(1)) //C7_FILIAL+C7_NUM+C7_ITEM+C7_SEQUEN
							If SC7->(DbSeek(xFilial("SC7")+Substr(SCR->CR_NUM,1,len(SC7->C7_NUM))+DBM->DBM_ITEM))
								lRet := PcoVldLan("000055","01","MATA097")
							EndIf
						EndIf

						DBM->(DBSkip())
					EndDo

				ElseIf SCR->CR_TIPO == "CP"
					dbSelectArea("SC3")
				EndIf
			EndIf
		Endif
		dbSelectArea("DBM")
		DbSetOrder(1)
		IF DbSeek(xFilial("DBM")+SCR->CR_TIPO + SCR->CR_NUM+ SCR->CR_GRUPO+ SCR->CR_ITGRP+ SCR->CR_USER+ SCR->CR_USERORI)
			dbSelectArea("SC7")
			DbSetOrder(1)
			IF DbSeek(xFilial("SC7")+Substr(SCR->CR_NUM,1,len(SC7->C7_NUM)))
				dbSelectArea("SCH")
				DbSetOrder(1)
				IF DbSeek(xFilial("SCH")+padr(SCR->CR_NUM,TAMSX3("CH_PEDIDO")[1])+SC7->C7_FORNECE+SC7->C7_LOJA+SC7->C7_ITEM+DBM->DBM_ITEMRA)
					lRet := PcoVldLan('000055','03','MATA097')
				ENDIF
			Endif
		ENDIF
		If !lRet
			PcoFreeBlq("000055")
			PcoFreeBlq("000058")
		EndIf

	EndIf

	RestArea(aAreaSC7)
	RestArea(aAreaSC1)
	RestArea(aAreaDBM)
	RestArea(aAreaSCH)
	RestArea(aArea)

Return lRet

//--------------------------------------------------------------------
/*/{Protheus.doc} SetOper()
Altera o conteudo da variavel estatica cOperid

@author jose.delmondes
@since 15/12/2017
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
Static Function A094SetOp( cId )
	cOperID	:= cId
Return

//--------------------------------------------------------------------
/*/{Protheus.doc} A094VrfLan()
Verifica se o pedido já existiram aprovações para o pedido e
consequentemente gravações de lançamentos na tabela AKD
@author Wesley Lossani
@since 30/12/2020
@version 1.0
@return lRet
/*/
//--------------------------------------------------------------------
Static Function A094VrfLan(cFilSCR,cNum,cTipo,cGrupo,cItemGrp,cTipCom )
	Local lRet 		:= .F.
	Local aAreaSCR	:= SCR->(GetArea())
	Local lRatCC     := .F.
	Local lPosCrTipo := SCR->(FieldPos("CR_TIPCOM")) > 0

	Default cFilSCR := cFilAnt
	Default cNum	:= ""
	Default cTipo 	:= ""
	Default cGrupo  := ""
	Default cItemGrp := ""
	Default cTipCom	:= ""

	dbSelectArea("SCR")
	SCR->(DbSetOrder(1)) //CR_FILIAL+CR_TIPO+CR_NUM+CR_NIVEL
	lRatCC := cTipo == 'IP' .AND. EMPTY(SC7->C7_CC) .AND. !EMPTY(cGrupo )
	If SCR->(DbSeek(cFilSCR+cTipo+cNum))
		While  !lRet .and. !Eof() .and. cFilSCR == SCR->CR_FILIAL .and. cTipo == SCR->CR_TIPO .and. cNum == AllTrim(SCR->CR_NUM )
			If !lRatCC .OR. (lRatCC .AND. cGrupo  == AllTrim(SCR->CR_GRUPO ))

				If SCR->CR_TIPO == "IP" .And.;
					(AllTrim(SCR->CR_GRUPO) <> AllTrim(cGrupo) .Or.;
				AllTrim(SCR->CR_ITGRP) <> AllTrim(cItemGrp) .Or.;
					If(lPosCrTipo,AllTrim(SCR->CR_TIPCOM),"") <> AllTrim(cTipCom))

						SCR->(DbSkip())
						Loop

					EndIf

				lRet := AllTrim(SCR->CR_STATUS) == '03' .and. !Empty(SCR->CR_DATALIB)
			Endif
			SCR->(DbSkip())
		EndDo
	EndIf

	RestArea(aAreaSCR)
Return lRet

/*/{Protheus.doc} CNCCfgMdl
	Configura em <oModel> o submodelo dos Fornecedores/Clientes do Contrato(CNCDETAIL)
@author philipe.pompeu
@since 12/01/2022
@return oModel, objeto, instância de MPFormModel
/*/
Static Function CNCCfgMdl(oModel)
	Local oStr5 	:= NIL
	Local nTipoCtr	:= 0

	If (SCR->CR_TIPO $ 'CT|IC|RV|IR|MD|IM')
		nTipoCtr := CNTXAlcTp( SCR->CR_NUM , SCR->CR_TIPO )

		If nTipoCtr == 1
			oStr5 := FwFormStruct(1,'CNC',{|cCampo| Alltrim(cCampo)+'|' $ "CNC_CODIGO|CNC_LOJA|CNC_NOME|"})
		Else
			oStr5 := FwFormStruct(1,'CNC',{|cCampo| Alltrim(cCampo)+'|' $ "CNC_CLIENT|CNC_LOJACL|CNC_NOMECL|"})
		EndIf

		oStr5:AddField(  "Planilha"															,;	// 	[01]  C   Titulo do campo
						"Planilha"															,;	// 	[02]  C   ToolTip do campo
						'CNC_NUMPLA'														,;	// 	[03]  C   Id do Field
						'C'																,;	// 	[04]  C   Tipo do campo
						TAMSX3("CNA_NUMERO")[1]											,;	// 	[05]  N   Tamanho do campo
						0																	,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						NIL																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.																)	// 	[14]  L   Indica se o campo é virtual

		oStr5:AddField(  "Tipo Pl."															,;	// 	[01]  C   Titulo do campo
						"Tipo Pl."															,;	// 	[02]  C   ToolTip do campo
						'CNC_TIPPLA'														,;	// 	[03]  C   Id do Field
						'C'																,;	// 	[04]  C   Tipo do campo
						TAMSX3("CNA_TIPPLA")[1]											,;	// 	[05]  N   Tamanho do campo
						0																	,;	// 	[06]  N   Decimal do campo
						NIL																,;	// 	[07]  B   Code-block de validação do campo
						NIL																,;	// 	[08]  B   Code-block de validação When do campo
						NIL																,;	//	[09]  A   Lista de valores permitido do campo
						.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
						NIL																,;	//	[11]  B   Code-block de inicializacao do campo
						NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
						NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
						.F.																)	// 	[14]  L   Indica se o campo é virtual

		oStr5:AddField(  "Descrição"															,;	// 	[01]  C   Titulo do campo
		"Descrição"															,;	// 	[02]  C   ToolTip do campo
		'CNC_DESCRI'														,;	// 	[03]  C   Id do Field
		'C'																,;	// 	[04]  C   Tipo do campo
		TAMSX3("CNA_DESCRI")[1]											,;	// 	[05]  N   Tamanho do campo
		0																	,;	// 	[06]  N   Decimal do campo
		NIL																,;	// 	[07]  B   Code-block de validação do campo
		NIL																,;	// 	[08]  B   Code-block de validação When do campo
		NIL																,;	//	[09]  A   Lista de valores permitido do campo
		.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
		NIL																,;	//	[11]  B   Code-block de inicializacao do campo
		NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
		.F.																)	// 	[14]  L   Indica se o campo é virtual

		oStr5:AddField(  "Total"															,;	// 	[01]  C   Titulo do campo
		"Total"															,;	// 	[02]  C   ToolTip do campo
		'CNC_VLTOT'														,;	// 	[03]  C   Id do Field
		'N'																,;	// 	[04]  C   Tipo do campo
		TAMSX3("CNA_VLTOT")[1]												,;	// 	[05]  N   Tamanho do campo
		TAMSX3("CNA_VLTOT")[2]												,;	// 	[06]  N   Decimal do campo
		NIL																,;	// 	[07]  B   Code-block de validação do campo
		NIL																,;	// 	[08]  B   Code-block de validação When do campo
		NIL																,;	//	[09]  A   Lista de valores permitido do campo
		.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
		NIL																,;	//	[11]  B   Code-block de inicializacao do campo
		NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
		.F.																)	// 	[14]  L   Indica se o campo é virtual

		oStr5:AddField(  "Dias Vcto"															,;	// 	[01]  C   Titulo do campo
		"Dias Vcto"															,;	// 	[02]  C   ToolTip do campo
		'CNC_DIASV'														,;	// 	[03]  C   Id do Field
		'N'																,;	// 	[04]  C   Tipo do campo
		5																	,;	// 	[05]  N   Tamanho do campo
		0																	,;	// 	[06]  N   Decimal do campo
		NIL																,;	// 	[07]  B   Code-block de validação do campo
		NIL																,;	// 	[08]  B   Code-block de validação When do campo
		NIL																,;	//	[09]  A   Lista de valores permitido do campo
		.F.																,;	//	[10]  L   Indica se o campo tem preenchimento obrigatório
		NIL																,;	//	[11]  B   Code-block de inicializacao do campo
		NIL																,;	//	[12]  L   Indica se trata-se de um campo chave
		NIL																,;	//	[13]  L   Indica se o campo pode receber valor em uma operação de update.
		.F.																)	// 	[14]  L   Indica se o campo é virtual

		oStr5:SetProperty("*",MODEL_FIELD_OBRIGAT,.F.)

		oModel:AddGrid('CNCDETAIL','FieldSCR',oStr5)
		oModel:GetModel('CNCDETAIL'):SetOnlyQuery(.T.)
		oModel:GetModel('CNCDETAIL'):SetOptional(.T.)

		If SCR->CR_TIPO $ 'IM'
			oModel:GetModel("GridDoc"):GetStruct():SetProperty("CNE_QUANT",MODEL_FIELD_OBRIGAT,.F.)
		ElseIf SCR->CR_TIPO $ 'IC|IR'
			oModel:GetModel("GridDoc"):GetStruct():SetProperty("*",MODEL_FIELD_OBRIGAT,.F.)
		EndIf
	EndIf
Return

/*/{Protheus.doc} CNCCfgView
	Configura em <oView> o submodelo dos Fornecedores/Clientes do Contrato(CNCDETAIL)
@author philipe.pompeu
@since 12/01/2022
@return oView, objeto, instância de FWFormView
/*/
Static Function CNCCfgView(oView)
	Local oStr5		:= NIL
	Local nTipoCtr	:= 0

	If SCR->CR_TIPO $ 'CT|RV|IC|IR|MD|IM'
		nTipoCtr := CNTXAlcTp( SCR->CR_NUM , SCR->CR_TIPO )

		If nTipoCtr == 1
			oStr5 := FwFormStruct(2,'CNC',{|cCampo| Alltrim(cCampo)+'|' $ "CNC_CODIGO|CNC_LOJA|CNC_NOME|"})
		Else
			oStr5 := FwFormStruct(2,'CNC',{|cCampo| Alltrim(cCampo)+'|' $ "CNC_CLIENT|CNC_LOJACL|CNC_NOMECL|"})
		EndIf

		oStr5:AddField( 'CNC_NUMPLA'														,;	// [01]  C   Nome do Campo
						'12'																,;	// [02]  C   Ordem
						"Planilha"																,;	// [03]  C   Titulo do campo//"Descrição"
						"Planilha"     														,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						'C'																	,;	// [06]  C   Tipo do campo
						'@!'																,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo

		oStr5:AddField( 'CNC_TIPPLA'														,;	// [01]  C   Nome do Campo
						'13'																,;	// [02]  C   Ordem
						"Tipo Pl."															,;	// [03]  C   Titulo do campo//"Descrição"
						"Tipo Pl."				     										,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						'C'																	,;	// [06]  C   Tipo do campo
						'@!'																,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo

		oStr5:AddField( 'CNC_DESCRI'														,;	// [01]  C   Nome do Campo
						'14'																,;	// [02]  C   Ordem
						"Descrição"																,;	// [03]  C   Titulo do campo//"Descrição"
						"Descrição"      									 					,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						"C"																	,;	// [06]  C   Tipo do campo
						"@!"																,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo

						oStr5:AddField( 'CNC_VLTOT'															,;	// [01]  C   Nome do Campo
						'15'																,;	// [02]  C   Ordem
						"Total"																,;	// [03]  C   Titulo do campo//"Descrição"
						"Total"				     											,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						"N"																	,;	// [06]  C   Tipo do campo
						PesqPict("CNA","CNA_VLTOT")											,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo

		oStr5:AddField( 'CNC_DIASV'															,;	// [01]  C   Nome do Campo
						'16'																,;	// [02]  C   Ordem
						"Dias Vcto"																,;	// [03]  C   Titulo do campo//"Descrição"
						"Dias Vcto"						     									,;	// [04]  C   Descricao do campo//"Descrição"
						NIL																	,;	// [05]  A   Array com Help
						"N"																	,;	// [06]  C   Tipo do campo
						'@E 99,999'                                    						,;	// [07]  C   Picture
						NIL																	,;	// [08]  B   Bloco de Picture Var
						NIL																	,;	// [09]  C   Consulta F3
						.F.																	,;	// [10]  L   Indica se o campo é alteravel
						NIL																	,;	// [11]  C   Pasta do campo
						NIL																	,;	// [12]  C   Agrupamento do campo
						NIL																	,;	// [13]  A   Lista de valores permitido do campo (Combo)
						NIL																	,;	// [14]  N   Tamanho maximo da maior opção do combo
						NIL																	,;	// [15]  C   Inicializador de Browse
						.T.																	,;	// [16]  L   Indica se o campo é virtual
						NIL																	,;	// [17]  C   Picture Variavel
						NIL																	)	// [18]  L   Indica pulo de linha após o campo

		oView:AddGrid('GridFor',oStr5,'CNCDETAIL')
	EndIf
Return


/*/{Protheus.doc} loadGridIt
	Realiza a carga do grid de itens da SC7 - Somente PC e AE
@author Leandro Fini
@since 07/2024
@return aLoad --> Dados da carga
/*/
Static Function loadGridIt(oModelGrid, lCopy, cMT094CPC)

Local aLoad 		:= {}
Local aFields		:= oModelGrid:GetStruct():aFields
Local aItens 		:= {}
Local nX			:= 1
Local nZ 			:= 0
Local cEntCtb 		:= ""
Local aStrField 	:= {}
Local lHasIpi		:= oModelGrid:HasField("C7_VALIPI")
Local lHasICMS		:= oModelGrid:HasField("C7_ICMSRET")
Local lHasCodGrp	:= oModelGrid:HasField("C7_CODGRP")
Local lHasCodite	:= oModelGrid:HasField("C7_CODITE")
Local aMT094CPC		:= {}
Local cAliasSC7		:= ""
Local cQuery		:= ""

Default cMT094CPC := ""

	aMT094CPC := StrTokArr(cMT094CPC,"|")

	if lHasIpi
		cFieldSC7 += '|C7_VALIPI'
	endif

	if lHasICMS
		cFieldSC7 += '|C7_ICMSRET'
	endif

	cEntCtb := StrTran(cFieldSC7,'|',',')

	for nX := 1 to len(aFields)
		aAdd(aStrField,aFields[nX][3])
	next nX

	cAliasSC7 := GetNextAlias()
	cQuery := " SELECT SC7.C7_NUM,SC7.C7_ITEM, SC7.C7_PRODUTO,SC7.C7_DESCRI,SC7.C7_UM,SC7.C7_SEGUM,SC7.C7_PRECO,SC7.C7_QUANT,SC7.C7_TOTAL,SC7.C7_MOEDA,SC7.C7_QTSEGUM,SC7.C7_VALFRE,SC7.C7_RESIDUO,SC7.C7_DESPESA,SC7.C7_SEGURO,SC7.C7_VALEMB,SC7.C7_ITEMGRD, SC7.R_E_C_N_O_" + cEntCtb
	cQuery += "FROM " + RetSqlName("SC7") + " SC7 "
	cQuery += "WHERE "
	cQuery += "			SC7.C7_FILIAL	= ? "
	cQuery += " 	AND SC7.C7_NUM		= ? "
	cQuery += "		AND SC7.C7_RESIDUO <> ? "
	cQuery += "		AND	SC7.D_E_L_E_T_ 	= ? "

	oQuery := FWPreparedStatement():New( ChangeQuery(cQuery) )

	oQuery:setString(1, FWxFilial("SC7"))
	oQuery:setString(2, SCR->CR_NUM)
	oQuery:setString(3, 'S')
	oQuery:setString(4, ' ')

	cQuery := oQuery:GetFixQuery()

	oQuery:Destroy()

	MpSysOpenQuery(cQuery,cAliasSC7)

	While !(cAliasSC7)->(EOF())

		SC7->(DbGoTo((cAliasSC7)->R_E_C_N_O_))

		aItens := {}
		nZ++
		for nX := 1 to len(aStrField)
			if (cAliasSC7)->(FieldPos(aStrField[nX])) > 0
				aAdd(aItens,(cAliasSC7)->&(aStrField[nX]))
			elseif aStrField[nX] == 'X_DMOEDA'
				aAdd(aItens,(cAliasSC7)->C7_MOEDA)
			elseif aStrField[nX] == 'C7_CODITE' .and. lHasCodite
				aAdd(aItens,IniAuxCod((cAliasSC7)->C7_PRODUTO,"C7_CODITE"))
			elseif aStrField[nX] == 'C7_CODGRP' .and. lHasCodGrp
				aAdd(aItens,IniAuxCod((cAliasSC7)->C7_PRODUTO,"C7_CODGRP"))
			elseif GetSx3Cache(aStrField[nX], "X3_CONTEXT") == "V" //caso seja virtual, carrega inicializador padrão
				aAdd(aItens,( & ( GetSx3Cache(aStrField[nX],"X3_RELACAO") ) ) )
			else
				aAdd(aItens,SC7->&(aStrField[nX]))
			endif
		next nX

		aAdd(aLoad,{nZ,aItens})

		(cAliasSC7)->(dbSkip())
	EndDo

	(cAliasSC7)->(dbCloseArea())


Return aLoad

/*/{Protheus.doc} A094GetDBM
	Obtém dados da DBM e retorna um alias com os dados.
@author juan.felipe
@since 23/04/2025
@param cNum, character, número do documento.
@param cItGrp, character, item do grupo de aprovação.
@param cTipCom, character, tipo de compras.
@param cGrupo, character, grupo de aprovação.
@param cUser, character, usuário do aprovador.
@param cAprov, character, código do aprovador.
@param lNextAlias, logical, indica se deve gerar o alias com base na função GetNextAlias ou o alias fixo DBMTMP.
@return cAlias, character, Alias da tabela com os dados.
/*/
Static Function A094GetDBM(cNum, cItGrp, cTipCom, cGrupo, cUser, cAprov, lNextAlias, lCust357)
    Local cQuery As Character
    Local oQuery As Object
    Local lPosCrTipo As Logical
    Local cAlias As Character
    Local nParamIndex As Numeric

    Default cNum := ''
    Default cItGrp := ''
    Default cTipCom := ''
    Default cGrupo := ''
    Default cUser := ''
    Default cAprov := ''
    Default lNextAlias := .F.
	Default lCust357 := .F.

	cAlias := Iif(lNextAlias, GetNextAlias(), "DBMTMP")
	lPosCrTipo  := SCR->(FieldPos("CR_TIPCOM")) > 0
	nParamIndex := 1

	cQuery := " SELECT DBM.DBM_NUM, DBM.DBM_ITEM, DBM.DBM_ITEMRA, DBM.DBM_APROV, DBM.R_E_C_N_O_ "
	cQuery += " FROM " + RetSQLName("DBM") + " DBM "
	cQuery += " WHERE "

	If FWModeAccess("DBM", 3) == "E"
		cQuery += " DBM.DBM_FILIAL = ? AND "
	EndIf

	cQuery += " DBM.DBM_NUM = ? AND "
	cQuery += " DBM.DBM_ITGRP = ? AND "

	If lPosCrTipo .AND. !Empty(cTipCom)
		cQuery += "DBM.DBM_TIPCOM = ? AND "
	EndIf

	cQuery += " DBM.DBM_GRUPO = ? AND "
	cQuery += " DBM.DBM_USER = ? AND "
	cQuery += " DBM.DBM_USAPRO = ? AND "
	cQuery += " DBM.D_E_L_E_T_ = ? "

	If lCust357
		cQuery += " AND DBM.DBM_XSTATU  = ?	"
	EndIf

	oQuery := FWPreparedStatement():New(cQuery)

    // Define os parâmetros dinamicamente
    If FWModeAccess("DBM", 3) == "E"
        oQuery:SetString(nParamIndex, xFilial("SC7"))
		nParamIndex++
    EndIf

    oQuery:SetString(nParamIndex, cNum)
	nParamIndex++
    oQuery:SetString(nParamIndex, cItGrp)
	nParamIndex++

    If lPosCrTipo .AND. !Empty(cTipCom)
        oQuery:SetString(nParamIndex, cTipCom)
		nParamIndex++
    EndIf

    oQuery:SetString(nParamIndex, cGrupo)
	nParamIndex++
    oQuery:SetString(nParamIndex, cUser)
	nParamIndex++
    oQuery:SetString(nParamIndex, cAprov)
	nParamIndex++
	oQuery:SetString(nParamIndex, Space(1))

	If lCust357
		nParamIndex++
		oQuery:SetString(nParamIndex, "02")
	EndIf

    // Abre a área com a query montada
	MpSysOpenQuery(oQuery:getFixQuery(), cAlias)
Return cAlias

/*/{Protheus.doc} A094DOCNF
	Aumento tamanho documento/serie, campo CR_NUM deve ser atualizado.

@author rodrigo.mpontes
@since 03/07/2026

@return lRet - (T) se atualizou SCR / (F) Não atualizou
/*/
Static Function A094DOCNF(nCRNumRec,cDocF1,cSerF1,cForF1,cLojF1)

Local nTamF1Doc	:= TamSX3("F1_DOC")[1]
Local nTamF1Ser	:= TamSX3("F1_SERIE")[1]
Local nTamF1For	:= TamSX3("F1_FORNECE")[1]
Local nTamF1Loj	:= TamSX3("F1_LOJA")[1]
Local nTamCRNum	:= TamSX3("CR_NUM")[1]
Local nTamCRTip	:= TamSX3("CR_TIPO")[1]
Local cCRDoc	:= ""
Local cCRSer	:= ""
Local cCRFor	:= ""
Local cCRLoj	:= ""
Local cCRChv	:= ""
Local cChvOld	:= ""
Local aArea		:= GetArea()
Local cUpd		:= ""
Local oUpd		:= Nil
Local lAtuCR	:= .F.
Local lContinua	:= .F.

Default nCRNumRec 	:= 0
Default cDocF1		:= ""
Default cSerF1		:= ""
Default cForF1		:= ""
Default cLojF1		:= ""

If nTamF1Doc > 9 .Or. nTamF1Ser > 3
	If nCRNumRec > 0
		SCR->(DbGoto(nCRNumRec))
		lContinua := .T.
	Elseif !Empty(cDocF1)
		cDocF1	:= PadR(cDocF1,9)
		cSerF1	:= PadR(cSerF1,3)
		cForF1	:= PadR(cForF1,nTamF1For)
		cLojF1	:= PadR(cLojF1,nTamF1Loj)
		cCRChv	:= cDocF1 + cSerF1 + cForF1 + cLojF1

		If SCR->(DbSeek(xFilial("SCR") + PadR("NF",nTamCRTip) + cCRChv))
			lContinua := .T.
		Endif
	Endif

	If lContinua .And. SCR->(!EOF())
		cCRDoc	:= SubsTr(SCR->CR_NUM,1,9)
		cChvOld	:= cCRDoc
		cCRDoc	:= PadR(cCRDoc,nTamF1Doc)
		cCRSer	:= SubsTr(SCR->CR_NUM,(9+1),3)
		cChvOld	+= cCRSer
		cCRSer	:= PadR(cCRSer,nTamF1Ser)
		cCRFor	:= SubsTr(SCR->CR_NUM,(9+3+1),nTamF1For)
		cChvOld	+= cCRFor
		cCRFor	:= PadR(cCRFor,nTamF1For)
		cCRLoj	:= SubsTr(SCR->CR_NUM,(9+3+nTamF1For+1),nTamF1Loj)
		cChvOld	+= cCRLoj
		cCRLoj	:= PadR(cCRLoj,nTamF1Loj)
		cCRChv	:= FwxFilial("SF1")+cCRDoc + cCRSer + cCRFor + cCRLoj
		cChvOld := PadR(cChvOld,nTamCRNum)

		If SF1->(DbSeek(cCRChv)) //Se encontrou CR NF legado
			cCRChv := PadR(StrTran(cCRChv,FwxFilial("SF1"),""),nTamCRNum)
			cUpd := " UPDATE " + RetSqlName("SCR") + " SET CR_NUM = '" + cCRChv + "' WHERE CR_NUM = '" + cChvOld + "'"
			oUpd := FWExecStatement():New(cUpd)

			cUpd := oUpd:GetFixQuery()
			TCSqlExec(cUpd)
			FreeObj(oUpd)
			lAtuCR := .T.
		Endif
	Endif
Endif

RestArea(aArea)

Return lAtuCR

/*/{Protheus.doc} CarrItemMk
Carrega o array static com os itens de marcação do grid MVC. Específico para SC com Alçada Contábil e Item de Medição.

@author	Rafael Riego
@since	10/02/2026
@param	oModelGrid, object, modelo de dados MVC referente ao grid de marcação
@param	lLiberacao, logical, verdadeiro caso liberação, falso em caso de rejeição
/*/
Static Function CarrItemMk(oModelGrid As Object, lLiberacao As Logical)

	Local nLinha		As Numeric
	Local cAliasSCR		As Character
	Local cChaveDoc		As Character
	Local cItemDocum    As Character
	Local cItgDocum		As Character
	Local cGrpDocum		As Character
	Local cNumDocum		As Character
	Local cQuery		As Character
	Local cUsrDocum		As Character

	aItensMark  := IIf(aItensMark == Nil, {}, aItensMark)
	cAliasSCR	:= GetNextAlias()
	cChaveDoc	:= SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)
	cItgDocum	:= SCR->CR_ITGRP
	cGrpDocum	:= SCR->CR_GRUPO
	cNumDocum	:= SCR->CR_NUM
	cUsrDocum	:= SCR->CR_USER

	DBM->(DbSetOrder(4))
	For nLinha:= 1 To oModelGrid:Length()
		oModelGrid:GoLine(nLinha)
		If oModelGrid:GetValue("X_C_MARCA")
			If SCR->CR_TIPO == "IM"
				cItemDocum := Left(oModelGrid:GetValue("CNE_ITEM") + Space(TamSX3("DBM_ITEM")[1]), TamSX3("DBM_ITEM")[1])
			Else
				cItemDocum := Left(oModelGrid:GetValue("C1_ITEM") + Space(TamSX3("DBM_ITEM")[1]), TamSX3("DBM_ITEM")[1])
			EndIf

			cQuery := " SELECT DBM.R_E_C_N_O_ AS RECNUM FROM " + RetSQLName("DBM") + " DBM "
			cQuery += " WHERE DBM.D_E_L_E_T_ = ? " //#1
			cQuery +=   " AND DBM.DBM_FILIAL = ? " //#2
			cQuery +=   " AND DBM.DBM_TIPO   = ? " //#3
			cQuery +=   " AND DBM.DBM_NUM    = ? " //#4
			cQuery +=   " AND DBM.DBM_ITEM   = ? " //#5
			cQuery +=   " AND DBM.DBM_USER   = ? " //#6
			cQuery +=   " AND DBM.DBM_GRUPO  = ? " //#7
			cQuery +=   " AND DBM.DBM_ITGRP  = ? " //#7
			cQuery +=   " ORDER BY DBM_NUM, DBM_USER, DBM_ITEM, DBM_GRUPO, DBM_ITGRP "

			cAliasSCR := MPSysOpenQuery(ChangeQuery(cQuery),,,,;
				{Space(1), FwXFilial("SCR"), SCR->CR_TIPO, SCR->CR_NUM, cItemDocum, SCR->CR_USER, SCR->CR_GRUPO, SCR->CR_ITGRP})

			While (cAliasSCR)->(!(EoF()))
				If SCR->CR_TIPO == "IM"
					cNumDocum  := Left(SCR->CR_NUM + Space(TamSX3("CNE_NUMMED")[1] + TamSX3("CNE_NUMERO")[1]),;
						TamSX3("CNE_NUMMED")[1] + TamSX3("CNE_NUMERO")[1])
					cItemDocum := oModelGrid:GetValue("CNE_ITEM")
				Else
					cNumDocum  := Left(SCR->CR_NUM + Space(TamSX3("C1_NUM")[1]), TamSX3("C1_NUM")[1])
					cItemDocum := oModelGrid:GetValue("C1_ITEM")
				EndIf
				AAdd(aItensMark,{(cAliasSCR)->RECNUM, IIf(!lLiberacao, "06", "03"), SCR->CR_TIPO, cNumDocum, cGrpDocum, cItgDocum,;
					cUsrDocum, cItemDocum})
				(cAliasSCR)->(DbSkip())
			End
			(cAliasSCR)->(DbCloseArea())
		EndIf
	Next nLinha

Return Nil

/*/{Protheus.doc} Aprova
Verifica se deve aprovar a SCR baseando nas pendências do usuário na tabela DBM.

@author Rafael Riego
@since	31/03/2026
@return logical, verdadeiro caso deva aprovar a SCR
/*/
Static Function Aprova(cChaveDoc As Character) As Logical

	Local aAreaDBM	As Array
	Local lAprova	As Logical
	Local nAprova	As Numeric

	aAreaDBM	:= DBM->(GetArea())
	lAprova		:= .T.
	nAprova		:= 0

	DBM->(DbSetOrder(1))
	DBM->(DbSeek(FwXFilial("DBM") + cChaveDoc)) //cChaveDoc	= SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)
	While DBM->(!EoF()) .And. DBM->(DBM_FILIAL + DBM_TIPO + DBM_NUM + DBM_GRUPO + DBM_ITGRP + DBM_USER) == FwxFilial("DBM") + cChaveDoc
		//Item pendente - encerra o laço com retorno negativo
		If DBM->DBM_XSTATU $ "01/02" //01=Aguardando nivel anterior; 02=Pendente	- DBM->DBM_APROV == "2"
			lAprova := .F.
			Exit
		ElseIf DBM->DBM_XSTATU $ "03/05" //03=Liberado; 05=Liberado outro aprov.	- DBM->DBM_APROV == "1"
			nAprova++
		EndIf
		DBM->(DbSkip())
	End

	lAprova := lAprova .And. nAprova > 0

	RestArea(aAreaDBM)

Return lAprova

/*/{Protheus.doc} Rejeita
Verifica se deve aprovar a SCR baseando nas pendências do usuário na tabela DBM.

@author Rafael Riego
@since	31/03/2026
@return logical, se deve aprovar a SCR
/*/
Static Function Rejeita(cChaveDoc As Character) As Logical

	Local aAreaDBM	As Array
	Local lRejeita	As Logical

	lRejeita := .T.

	aAreaDBM := DBM->(GetArea())

	DBM->(DbSetOrder(1))
	DBM->(DbSeek(FwXFilial("DBM") + cChaveDoc)) //cChaveDoc	= SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)
	While DBM->(!EoF()) .And. DBM->(DBM_FILIAL + DBM_TIPO + DBM_NUM + DBM_GRUPO + DBM_ITGRP + DBM_USER) == FwxFilial("DBM") + cChaveDoc
		//Item pendente ou aprovado - não deve rejeitar o item
		If !(DBM->DBM_XSTATU $ "04/06/07") //04=Bloqueado; 06=Rejeitado; 07=Rej/Bloq outro aprov. - DBM->DBM_APROV != "3"
			lRejeita := .F.
			Exit //encerra o laço em caso de negativa
		EndIf
		DBM->(DbSkip())
	End

	RestArea(aAreaDBM)

Return lRejeita

/*/{Protheus.doc} AjstReprov
Verifica e ajusta itens que foram aprovados mesmo já tendo sido reprovados anteriormente.

@author Rafael Riego
@since	01/04/2026
@return logical, se deve aprovar a SCR
/*/
Static Function AjstReprov(cChaveDoc As Character)

	Local aAreaDBM	As Array
	Local lAprova	As Logical

	aAreaDBM	:= DBM->(GetArea())
	lAprova		:= .T.

	DBM->(DbSetOrder(1))
	DBM->(DbSeek(FwXFilial("DBM") + cChaveDoc)) //cChaveDoc	= SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)
	While DBM->(!EoF()) .And. DBM->(DBM_FILIAL + DBM_TIPO + DBM_NUM + DBM_GRUPO + DBM_ITGRP + DBM_USER) == FwxFilial("DBM") + cChaveDoc
		//Item a ser corrigido
		If DBM->DBM_APROV == "1" .And. DBM->DBM_XSTATU $ "04/06/07" //04=Bloqueado; 06=Rejeitado; 07=Rej/Bloq outro aprov.
			RecLock("DBM", .F.)
			DBM->DBM_APROV := "3"
			DBM->(MsUnlock())
		EndIf
		DBM->(DbSkip())
	End

	RestArea(aAreaDBM)

Return Nil

/*/{Protheus.doc} AprovRejei
Aprova ou rejeita item da alçada. Específico para SC com Alçada Contábil e Item de Medição.

@author	Rafael Riego
@since	10/02/2026
@param	oModel, object, modelo de dados MVC
@param	lLiberacao, logical, verdadeiro caso liberação, falso em caso de rejeição
@param	cNivel, character, nível do usuário que realizou a aprovação/rejeição
@return logical, retorna se a operação foi executada com sucesso
/*/
Static Function AprovRejei(oModel As Object, lLiberacao As Logical, cNivel As Character) As Logical

	Local aAprovador	As Array
	Local aArea			As Array
	Local aBind			As Array
	Local cAliasDBM		As Character
	Local cChave		As Character
	Local cChaveDoc		As Character
	Local cChaveDBM		As Character
	Local lOK			As Logical
	Local nAprovador	As Numeric
	Local nItem			As Numeric

	CarrItemMk(oModel:GetModel("GridDoc"), lLiberacao)

	cChaveDoc	:= SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)
	lOK			:= .T.

	If SCR->CR_TIPO == "IM"
		cChaveDBM := Left(SCR->CR_NUM, TamSX3("CNE_NUMMED")[1] + TamSX3("CNE_NUMERO")[1])
	Else
		cChaveDBM := Left(SCR->CR_NUM, TamSX3("C1_NUM")[1])
	EndIf

	If lLiberacao
		aAprovador := RetUsrAprv(SCR->CR_TIPO, SCR->CR_NUM, cNivel, SCR->CR_GRUPO, SCR->CR_ITGRP)
	EndIf

	aArea := {SCR->(GetArea()), DBM->(GetArea())}

	For nItem := 1 to Len(aItensMark)
		DBM->(DbGoTo(aItensMark[nItem][1]))

		If !lLiberacao .And. DBM->DBM_TIPO == "SC"
			DbSelectArea("SC1")
			SC1->(DbSetOrder(1))
			If SC1->(DbSeek(FwXFilial("SC1") + aItensMark[nItem][4] + DBM->DBM_ITEM))
				If RecLock("SC1",.F.)
					SC1->C1_APROV := "R"
					SC1->(MsUnLock())
				EndIf
			EndIf
		EndIf

		aBind := {Space(1), FwXFilial("DBM"), DBM->DBM_TIPO, DBM->DBM_ITEM}

		cQuery := " SELECT DBM.R_E_C_N_O_ DBMRECNO "
		cQuery += " FROM " + RetSQLName("DBM") + " DBM "
		cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
		cQuery +=   " AND DBM.DBM_FILIAL = ? "
		cQuery +=   " AND DBM.DBM_TIPO = ? "
		cQuery +=   " AND DBM.DBM_ITEM = ? "

		//Procura por todos os grupos que contém aquele item
		If !lLiberacao
			cQuery += " AND DBM.DBM_NUM LIKE ? "
			AAdd(aBind, cChaveDBM + "%")
		Else
			cQuery += " AND DBM.DBM_GRUPO = ? "
			cQuery += " AND DBM.DBM_ITGRP = ? "
			cQuery += " AND DBM.DBM_NUM = ? "
			AAdd(aBind, DBM->DBM_GRUPO)
			AAdd(aBind, DBM->DBM_ITGRP)
			AAdd(aBind, DBM->DBM_NUM)
		EndIf

		cAliasDBM := MPSysOpenQuery(ChangeQuery(cQuery),,,, aBind)

		While (cAliasDBM)->(!(EoF()))
			DBM->(DbGoTo((cAliasDBM)->DBMRECNO))
			If !lLiberacao
				//Caso de rejeição deve bloquear todos sempre
				If DBM->DBM_XSTATU <> "06"
					RecLock("DBM",.F.)
					DBM->DBM_XSTATU := IIf(DBM->DBM_USER == RetCodUsr(), "06", "07")
					DBM->DBM_APROV	:= "3"
					DBM->DBM_XOBSER	:= FwFldGet("CR_OBS")
					DBM->(MsUnLock())
				EndIf
			Else
				For nAprovador := 1 To Len(aAprovador)
					//Aprova caso o usuário pertença ao mesmo nível do usuário que realizou a aprovação
					If DBM->DBM_USER == aAprovador[nAprovador]
						RecLock("DBM",.F.)
						DBM->DBM_XSTATU := IIf(DBM->DBM_USER == RetCodUsr(), "03", "05")
						DBM->DBM_APROV	:= "1"
						DBM->DBM_XOBSER	:= FwFldGet("CR_OBS")
						DBM->(MsUnLock())
					EndIf
				Next nAprovador
			EndIf
			(cAliasDBM)->(DbSkip())
		End

		(cAliasDBM)->(DbCloseArea())
	Next nItem

	AEval(aArea, {|area| RestArea(area)})

	//Independente se for uma liberação ou rejeição, verifica se deve aprovar a SCR
	If Aprova(cChaveDoc)
		If SCR->CR_TIPO == "IM"
			lOK := GCTAlcEnt(oModelCT, MODEL_OPERATION_UPDATE, 4, SCR->CR_TIPO, SCR->CR_NUM,,)
		Else
			A097ProcLib(SCR->(Recno()), 2,,,,, dDataBase, oModelCT)
			lOK := .T.
		EndIf

		AjstReprov(cChaveDoc)
	ElseIf Rejeita(cChaveDoc)
		lOK := .F.
		If SCR->CR_TIPO == "IM"
			lOK := CnRejDoc(SCR->CR_TIPO)
		Else
			MaAlcDoc({SCR->CR_NUM, SCR->CR_TIPO,, SCR->CR_APROV,, SCR->CR_GRUPO,,,, dDataBase, FwFldGet("CR_OBS")},;
				dDataBase, 7,,, SCR->CR_ITGRP,,,, cChave)
			lOK := .T.
		EndIf
	EndIf

	FwFreeArray(aAprovador)

	AEval(aArea, {|area| RestArea(area)})

Return lOK

/*/{Protheus.doc} RetUsrAprv
Retorna todos os usuários do grupo (presente na alçada) referente ao aprovador atual.

@author	Rafael Riego
@since	06/05/2026
@param	cTipo, numeric, tipo do documento
@param	cNumDocum, numeric, número do documento
@param	cNivel, numeric, nível da alçada
@param	cGrupo, numeric, grupo do aprovador
@return	array, aprovadores do mesmo nível do usuário atual
/*/
Static Function RetUsrAprv(cTipo As Character, cNumDocum As Character, cNivel As Character, cGrupo As Character, cItemGrp As Character) As Array

	Local cAliasUser As Character
	Local aAprovador As Array

	aAprovador := {}

	cQuery := " SELECT CR_USER "
	cQuery += " FROM " + RetSQLName("SCR") + " SCR "
	cQuery += " WHERE SCR.D_E_L_E_T_ = ? "
	cQuery +=   " AND SCR.CR_FILIAL = ? "
	cQuery +=   " AND SCR.CR_TIPO = ? "
	cQuery +=   " AND SCR.CR_NUM = ? "
	cQuery +=   " AND SCR.CR_NIVEL = ? "
	cQuery +=   " AND SCR.CR_GRUPO = ? "
	cQuery +=   " AND SCR.CR_ITGRP = ? "

	cAliasUser := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1), FwXFilial("SCR"), cTipo, cNumDocum, cNivel, cGrupo, cItemGrp})

	While (cAliasUser)->(!(EoF()))
		AAdd(aAprovador, (cAliasUser)->CR_USER)
		(cAliasUser)->(DbSkip())
	End

	(cAliasUser)->(DbCloseArea())

Return aAprovador

/*/{Protheus.doc} AtuStMedic
Atualiza status unificado da medição (tabela CND).

@author	Rafael Riego
@since	06/05/2026
@param	nOperacao, numeric, operação sendo executada
@param	cStatus, character, status a ser gravado
@return	 logical, se liberou medição ou não
/*/
Static Function AtuStMedic(nOperacao As Numeric, cStatus As Character) As Logical

	Local aArea		As Array
	Local cMedicao	As Character
	Local lLibera	As Logical

	aArea		:= {CND->(GetArea()), GetArea()}
	cMedicao	:= Left(SCR->CR_NUM, TamSX3("CNE_NUMMED")[1])
	lLibera		:= .F.

	CND->(DbSetOrder(4)) //CND_FILIAL + CND_NUMMED
	CND->(DbSeek(FwXFilial("CND") + cMedicao))

	//Se medição finalizada (sem itens pendentes e com algum item liberado) atualiza
	If DocumAprov("IM", cMedicao)
		lLibera := .T.
		CND->(RecLock("CND", .F.))
		CND->CND_ALCAPR := "L"		//"L" = Alçada Liberada
		CND->CND_SITUAC := cStatus	//"E" = Encerrado; "A" = Aprovado
		CND->(MsUnlock())
	ElseIf nOperacao == 5 .Or. nOperacao == 6
		// só atulizar para bloqueado/Rejeitado quando TODOS os itens tiverem esse mesmo status
		If Reprovado("IM", cMedicao, 5) .Or. Reprovado("IM", cMedicao, 6)
			CND->(RecLock("CND", .F.))
			// Se Recusa (5), status = 'R'. Se Bloqueio (6), status = 'B'
			CND->CND_ALCAPR := CND->CND_SITUAC := IIf(nOperacao == 5, "R", "B")
			CND->(MsUnlock())
		EndIf
	EndIf

	AEval(aArea, {|area| RestArea(area)})

Return lLibera

/*/{Protheus.doc} AtuStCNE
Atualiza item da tabela CNE (itens da medição).

@author	Rafael Riego
@since	06/05/2026
@param	nOperacao, numeric, operação sendo executada
/*/
Static Function AtuStCNE(nOperacao As Numeric)

	Local aArea		As Array
	Local cItemDBM	As Character
	Local cContrato	As Character
	Local cNumDoc	As Character
	Local cMedicao	As Character
	Local cPlanilha	As Character
	Local nItem		As Numeric
	Local nTamanho	As Numeric

	aArea		:= {CND->(GetArea()), CNE->(GetArea()), GetArea()}
	nTamanho	:= TamSX3("CR_NUM")[1]
	cNumDoc		:= Left(SCR->CR_NUM	+ Space(nTamanho), nTamanho)
	cMedicao	:= Left(cNumDoc		+ Space(TamSX3("CNE_NUMMED")[1]), TamSX3("CNE_NUMMED")[1])
	cPlanilha	:= SubStr(cNumDoc 	+ Space(TamSX3("CNE_NUMERO")[1]), TamSX3("CNE_NUMMED")[1] + 1, TamSX3("CNE_NUMERO")[1])

	CND->(DbSetOrder(4)) //CND_FILIAL + CND_NUMMED
	CND->(DbSeek(FwXFilial("CND") + cMedicao))
	cContrato	:= CND->CND_CONTRA
	cRevisao	:= CND->CND_REVISA
	CNE->(DbSetOrder(1)) //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED + CNE_ITEM

	nTamanho := TamSX3("DBM_ITEM")[1]

	For nItem := 1 To Len(aItensMark)
		cItemDBM  := Left(aItensMark[nItem][8] + Space(nTamanho), nTamanho)
		If CNE->(DbSeek(FwXFilial("CNE") + cContrato + cRevisao + cPlanilha + cMedicao + cItemDBM))
			If nOperacao == 1
				AjustNivel((cMedicao + cPlanilha))
				//Só libera caso o item esteja totalmente aprovado
				If ItemAprov("IM", (cMedicao + cPlanilha), cItemDBM)
					CNE->(RecLock("CNE", .F.))
					CNE->CNE_XSITUA := "L"
					CNE->(MsUnlock())
				EndIf
			ElseIf nOperacao == 5 .Or. nOperacao == 6
				CNE->(RecLock("CNE",.F.))
				CNE->CNE_XSITUA := IIf(nOperacao == 5, "R", "B")
				CNE->(MsUnlock())
			EndIf
		EndIf
	Next nItem

	AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} AtuStSC1
Atualiza item da tabela SC1 (Solicitação de Compras).

@author	Rafael Riego
@since	06/05/2026
@param	nOperacao, numeric, operação sendo executada
/*/
Static Function AtuStSC1(nOperacao As Numeric)

	Local aArea		As Array
	Local cItemDBM	As Character
	Local cNumDoc	As Character
	Local cObs		As Character
	Local cObs2		As Character
	Local cStatus	As Character
	Local dSLADco   As Date
	Local dSLADut   As Date
	Local lAprovada	As Logical
	Local nItem		As Numeric
	Local nSLADco   As Numeric
	Local nSLAdut   As Numeric
	Local nTamanho	As Numeric

	aArea		:= {SC1->(GetArea()), GetArea()}
	nTamanho	:= TamSX3("CR_NUM")[1]
	cNumDoc		:= Left(SCR->CR_NUM	+ Space(nTamanho), nTamanho)
	cNumDoc		:= Left(cNumDoc		+ Space(TamSX3("C1_NUM")[1]), TamSX3("C1_NUM")[1])
	nTamanho 	:= TamSX3("DBM_ITEM")[1]
	nSLADco		:= 0
	nSLAdut		:= 0
	dSLADco		:= CToD("//")
	dSLADut		:= CToD("//")
	cObs		:= SCR->CR_OBS
	cObs2		:= ""

	SC1->(DbSetOrder(1)) //C1_FILIAL + C1_NUM + C1_ITEM + C1_ITEMGRD
	SC1->(DbSeek(FwXFilial("SC1") + cNumDoc))
	Z06->(DbSetOrder(1))

	For nItem := 1 To Len(aItensMark)
		cItemDBM  := Left(aItensMark[nItem][8] + Space(nTamanho), nTamanho)
		If SC1->(DbSeek(FwXFilial("SC1") + cNumDoc + cItemDBM))
			If nOperacao == 1
				AjustNivel(SC1->C1_NUM)
				//Só libera caso o item esteja totalmente aprovado
				If ItemAprov("SC", SC1->C1_NUM, cItemDBM)
					lAprovada := .T.
					If Z06->(DbSeek(FwXFilial("Z06") + SC1->C1_XTPREQ))
						nSLADco := Z06->Z06_DCORRI
						nSLAdut := Z06->Z06_DUTEIS
						dSLADco := dDatabase + nSLADco //SomDiaUt(dDatabase,nSLADco) //dDatabase + nSLADco
						dSLADut := U_C_SomaDU(dDatabase, nSLAdut, SC1->C1_XCODCOM) //dDatabase + nSLAdut
					EndIf
					SC1->(RecLock("SC1", .F.))
					SC1->C1_XCODREQ := SC1->C1_XTPREQ
					SC1->C1_XSLADCO := dSLADco
					SC1->C1_XSLADUT := dSLADut
					SC1->C1_XDTLIBE := dDatabase
					SC1->C1_XHRAPR  := Time()
					SC1->C1_XUSRLIB := UsrRetName(RetCodUsr())
					SC1->C1_APROV   := "L"
					SC1->(MsUnlock())
				EndIf
				cObs2 := cObs + Chr(13) + Chr(10) + " Aprovada por " + __cUserId + "-" + cUserName + " em " +;
					DToC(Date()) + IIf(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()
				cStatus := "SC Aprovada" + IIf(lAprovada, "", " ( Aguardando nivel superior)")
				U_GRVMOVSC(SC1->C1_FILIAL, SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_PRODUTO, cStatus, "", cObs2)
			ElseIf nOperacao == 5 .Or. nOperacao == 6
				SC1->(RecLock("SC1", .F.))
				SC1->C1_XCODREQ := ""
				SC1->C1_XSLADCO := CToD("//")
				SC1->C1_XSLADUT := CToD("//")
				SC1->C1_XDTLIBE := CToD("//")
				SC1->C1_XHRAPR  := ""
				SC1->C1_XUSRLIB := ""
				SC1->C1_APROV   := If(nOperacao == 5, "R", "B")
				SC1->(MsUnlock())
				cObs2 := cObs + Chr(13) + Chr(10) + IIf(nOperacao == 5, " Recusada"," Bloqueada") + " por " + __cUserId + "-" +;
					cUserName + " em " + DToC(Date()) + IIf(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()
				cStatus := IIf(nOperacao == 5, "SC Recusada", "SC Bloqueada")
				U_GRVMOVSC(SC1->C1_FILIAL, SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_PRODUTO, cStatus, "", cObs2)
			EndIf
		EndIf
	Next nItem

	AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} DocumAprov
Verifica se o documento está aprovado ou ainda aguardando aprovação/rejeição.

@author	Rafael Riego
@since	06/05/2026
@param	cTipoDoc, character, tipo do documento
@param	cNumDoc, object, número do documento
@return	logical, verdadeiro caso tenha um item aprovado e não tenha pendências
/*/
Static Function DocumAprov(cTipoDoc As Character, cNumDoc As Character) As Logical

	Local cAliasDBM	As Character
	Local cQuery	As Character
	Local lDocAprov	As Logical

	Default cItemDBM := ""

	lDocAprov	:= .F.

	cQuery := " SELECT DBM.DBM_XSTATU "
	cQuery += " FROM " + RetSQLName("DBM") + " DBM "
	cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
	cQuery +=   " AND DBM.DBM_FILIAL = ? "
	cQuery +=   " AND DBM.DBM_TIPO = ? "
	cQuery +=   " AND DBM.DBM_NUM LIKE ? "

	cAliasDBM := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1), FwXFilial("DBM"), cTipoDoc, cNumDoc + "%"})

	While (cAliasDBM)->(!(EoF()))
		If (cAliasDBM)->DBM_XSTATU $ "01/02"//01=Aguardando nivel anterior; 02=Pendente		- (cAliasDBM)->DBM_APROV == "2"
			lDocAprov := .F.
			Exit
		ElseIf (cAliasDBM)->DBM_XSTATU $ "03/05" //03=Liberado; 05=Liberado outro aprov.	- (cAliasDBM)->DBM_APROV == "1"
			lDocAprov :=  .T. //Se existe um item aprovado e nenhum aguardando significa que pode encerrar a medição
		EndIf
		(cAliasDBM)->(DbSkip())
	End

	(cAliasDBM)->(DbCloseArea())

Return lDocAprov

/*/{Protheus.doc} ItemAprov
Confere se todos os aprovadores ja aprovaram o item.

@author	Rafael Riego
@since	06/05/2026
@param	cTipoDoc, character, tipo do documento
@param	cNumDoc, object, número do documento
@param	cItemDBM, character, item do documento
@return	logical, verdadeiro caso documento esteja totalmente aprovado
/*/
Static Function ItemAprov(cTipoDoc As Character, cNumDoc As Character, cItemDBM As Character) As Logical

	Local aBind		As Array
	Local cQuery	As Character

	Default cItemDBM := ""

	cQuery := " SELECT COUNT(0) ITEMPEND"
	cQuery += " FROM " + RetSQLName("DBM") + " DBM "
	cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
	cQuery +=   " AND DBM.DBM_FILIAL = ? "
	cQuery +=   " AND DBM.DBM_TIPO = ? "
	cQuery +=   " AND DBM.DBM_NUM LIKE ? "
	cQuery +=   " AND DBM.DBM_XSTATU NOT IN (?, ?) "

	aBind := {Space(1), FwXFilial("DBM"), cTipoDoc, cNumDoc + "%", "03", "05"}

	If !(Empty(cItemDBM))
		cQuery	+= " AND DBM.DBM_ITEM = ? "
		AAdd(aBind, cItemDBM)
	EndIf

Return MpSysExecScalar(ChangeQuery(cQuery), "ITEMPEND", aBind) == 0

/*/{Protheus.doc} Reprovado
Verifica se TODOS os itens DBM do documento estão bloqueados OU rejeitados.

@author	Rafael Riego
@since	06/05/2026
@param	cTipoDoc, character, tipo do documento
@param	cNumDoc, object, número do documento
@param	nOperacao, numeric, operação sendo realizada
@return	logical, verdadeiro caso documento esteja totalmente reprovado/bloqueado.
/*/
Static Function Reprovado(cTipoDoc As Character, cNumDoc As Character, nOperacao As Numeric) As Logical

	Local aBind		As Array
	Local cQuery	As Character

	cQuery := " SELECT COUNT(0) ITEMPEND"
	cQuery += " FROM " + RetSQLName("DBM") + " DBM "
	cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
	cQuery +=   " AND DBM.DBM_FILIAL = ? "
	cQuery +=   " AND DBM.DBM_TIPO = ? "
	cQuery +=   " AND DBM.DBM_NUM LIKE ? "
	cQuery +=   " AND DBM.DBM_XSTATU NOT IN (?, ?)

	//07 = Bloqueado/Rejeitado por outro aprovador
	aBind := {Space(1), FwXFilial("DBM"), cTipoDoc, cNumDoc + "%", "07"}

	//Bloqueado = 04 e Rejeitado = 06
	If nOperacao == 5
		AAdd(aBind, "06")
	Else
		AAdd(aBind, "04")
	EndIf

Return MpSysExecScalar(ChangeQuery(cQuery), "ITEMPEND", aBind) == 0

/*/{Protheus.doc} AjustaSCR
Realiza ajuste dos registros da tabela SCR com base nos itens da tabela DBM.

@author	Rafael Riego
@since	06/05/2026
@param	cDocumento, object, número do documento
@param	cTipo, character, tipo do documento
/*/
Static Function AjustaSCR(cDocumento As Character, cTipo As Character)

	Local cNumDoc		As Character
	Local cChaveDoc		As Character
	Local cQuery		As Character
	Local lVoltaNivl	As Logical
	Local nAprovado		As Numeric
	Local nPendente		As Numeric
	Local nRejeitado	As Numeric

	aArea := {SCR->(FwGetArea()), DBM->(FwGetArea()), FwGetArea()}
	If cTipo == "IM"
		cNumDoc	:= Left(AllTrim(cDocumento), TamSX3("CNE_NUMMED")[1] + TamSX3("CNE_NUMERO")[1]) //Medição + Planilha
	Else
		cNumDoc := Left(AllTrim(cDocumento), TamSX3("C1_NUM")[1])
	EndIf

	cQuery := " SELECT SCR.R_E_C_N_O_ SCRRECNO "
	cQuery += " FROM " + RetSQLName("SCR") + " SCR "
	cQuery += " WHERE SCR.D_E_L_E_T_ = ? "
	cQuery +=   " AND SCR.CR_FILIAL = ? "
	cQuery +=   " AND SCR.CR_TIPO = ? "
	cQuery +=   " AND SCR.CR_NUM LIKE ? "
	cQuery +=   " AND SCR.CR_STATUS IN (?, ?) "

	cAliasSCR := MPSysOpenQuery(ChangeQuery(cQuery),,,,;
				{Space(1), FwXFilial("SCR"), cTipo, cNumDoc + "%", "01", "02"})

	DBM->(DbSetOrder(1))

	//Percorre todos os usuários para realizar correção da SCR
	While (cAliasSCR)->(!(EoF()))
		SCR->(DbGoTo((cAliasSCR)->SCRRECNO))

		nPendente	:= 0
		nAprovado	:= 0
		nRejeitado	:= 0
		lVoltaNivl	:= .F.

		cChaveDoc := FwXFilial("DBM") + SCR->(CR_TIPO + CR_NUM + CR_GRUPO + CR_ITGRP + CR_USER)

		DBM->(DbSeek(cChaveDoc))
		While DBM->(!EoF()) .And. DBM->(DBM_FILIAL + DBM_TIPO + DBM_NUM + DBM_GRUPO + DBM_ITGRP + DBM_USER) == cChaveDoc
			//Item pendente - Não deve aprovar o item SCR
			If DBM->DBM_XSTATU $ "01/02" //01=Aguardando nivel anterior; 02=Pendente	- DBM->DBM_APROV == "2
				nPendente++
				If DBM->DBM_XSTATU == "01"
					lVoltaNivl := .T.
				EndIf
				Exit //encerra o laço em caso de negativa
			ElseIf DBM->DBM_XSTATU $ "03/05" //03=Liberado; 05=Liberado outro aprov.	- DBM->DBM_APROV == "1"
				nAprovado++
			Else //04=Bloqueado; 06=Rejeitado; 07=Rej/Bloq outro aprov.					- DBM->DBM_APROV == "3"
				nRejeitado++
			EndIf
			DBM->(DbSkip())
		End

		//Apenas sem itens pendentes
		If nPendente == 0
			//Se houver 1 aprovado e os demais rejeitados = aprova ; nenhuma pendência e todos rejeitados = reprovado
			RecLock("SCR", .F.)
			SCR->CR_STATUS := IIf(nAprovado > 0, "03", "06")
			SCR->(MsUnlock())
		ElseIf lVoltaNivl 
			//Volta nível da SCR para "Aguardando Nível anterior"
			RecLock("SCR", .F.)
			SCR->CR_STATUS := "01"
			SCR->(MsUnlock())
		EndIf
		(cAliasSCR)->(DbSkip())
	End

	(cAliasSCR)->(DbCloseArea())

	AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} CorrigeSC1
Efetua a correção da aprovação da SC1 com base no campo DBM_XSTATU (Status da linha da alçada).

@author 	Rafael Riego
@since 		12/05/2026
@param		cNumDoc, character, filial do rateio
@param		cTipoDoc, character, código da solicitação
/*/
Static Function CorrigeSC1(cNumDoc As Character, cTipoDoc As Character)

	Local aBind		As Array
	Local aArea		As Array
	Local cFiliSC1	As Character
	Local cDocSC1	As Character
	Local cQuery	As Character
	Local nTamanho 	As Numeric

	aArea := {SC1->(GetArea()), GetArea()}

	cQuery := " SELECT DISTINCT DBM.DBM_ITEM "
	cQuery += " FROM " + RetSQLName("DBM") + " DBM "
	cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
	cQuery +=   " AND DBM.DBM_FILIAL = ? "
	cQuery +=   " AND DBM.DBM_TIPO = ? "
	cQuery +=   " AND DBM.DBM_NUM LIKE ? "
	cQuery +=   " AND DBM.DBM_XSTATU IN (?, ?, ?)

	aBind := {Space(1), FwXFilial("DBM"), cTipoDoc, cNumDoc + "%", "04", "06", "07"}

	cAliasDBM := MPSysOpenQuery(ChangeQuery(cQuery),,,, aBind)

	cFiliSC1	:= FwXFilial("SC1")
	cDocSC1		:= Left(cNumDoc + Space(TamSX3("C1_NUM")[1]), TamSX3("C1_NUM")[1])
	nTamanho	:= TamSX3("DBM_ITEM")[1]

	While (cAliasDBM)->(!(EoF()))
		If SC1->(DbSeek(cFiliSC1 + cDocSC1 + Left((cAliasDBM)->DBM_ITEM, nTamanho))) .And. SC1->C1_APROV == "L"
			//Caso item conste como rejeitado ou bloqueado restaura
			RecLock("SC1", .F.)
			SC1->C1_APROV	:= "R"
			SC1->C1_NOMAPRO	:= ""
			SC1->(MsUnlock())

			PcoDetLan("000058", "01", "MATA097", .T.)  //Estorna lançamento

			SCRatCC(SC1->C1_FILIAL, SC1->C1_NUM, SC1->C1_ITEM, .T.)
		EndIf
		(cAliasDBM)->(DbSkip())
	End

	(cAliasDBM)->(DbCloseArea())

	AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} SCRatCC
Executa chamada do PcoDetLan para rateios com centro de custo.

@obs		Cópia da função static SCRatCC do fonte padrão MATA097.PRX
@author 	Rafael Riego
@since 		12/05/2026
@param		cFilRateio, character, filial do rateio
@param		cSolicitac, character, código da solicitação
@param		cItem, character, item da solicitação
@param		lDelete, logical, se é uma deleção ou inclusão
/*/
Static Function SCRatCC(cFilRateio As Character, cSolicitac As Character, cItem As Character, lDelete As Logical)

	Local aArea			As Array
	Local cAliasSCX		As Character
	Local cQuery		As Character
	Local oStatement	As Object

	aArea		:= {SCX->(GetArea()), GetArea()}
	cAliasSCX	:= GetNextAlias()
	cQuery		:= ""

	cQuery := " SELECT SCX.R_E_C_N_O_ AS RECNO "
	cQuery += " FROM " + RetSQLName("SCX") + " SCX "
	cQuery += " WHERE SCX.CX_FILIAL = ? "
	cQuery +=   " AND SCX.CX_SOLICIT = ? "
	cQuery +=   " AND SCX.CX_ITEMSOL = ? "
	cQuery +=   " AND SCX.D_E_L_E_T_ = ? "

	oStatement := FwExecStatement():New(cQuery)

	oStatement:SetString(1, cFilRateio)
	oStatement:SetString(2, cSolicitac)
	oStatement:SetString(3, cItem)
	oStatement:SetString(4, " ")

	oStatement:OpenAlias(cAliasSCX)

	While (cAliasSCX)->(!(EoF()))
		SCX->(DbGoTo((cAliasSCX)->RECNO))

		PcoDetLan("000058", "03", "MATA097", lDelete)

		(cAliasSCX)->(DbSkip())
	End

	(cAliasSCX)->(DbCloseArea())

	FreeObj(oStatement)

	AEval(aArea, {|area| RestArea(area)})

	FwFreeArray(aArea)

Return Nil

/*/{Protheus.doc} AjustNivel
Verifica e disponibiliza o próximo nível para aprovação.

@author Unknown
@since 	12/01/2022
@obs	retirada do fonte MT094END_PE.PRW
@param	cNumdoc, character, número do documento
/*/
Static Function AjustNivel(cNumDoc As Character)

	Local aAreaSCR := SCR->(GetArea())
	Local aAreaDBM := DBM->(GetArea())
	Local cQuery   := ""
	Local cAlSCR   := GetNextAlias()
	Local cTipSCR  := SCR->CR_TIPO
	Local cNivSCR  := SCR->CR_NIVEL
	Local lAtuNivel:= .T.
	Local lEncerra := .F.

	Default cNumDoc := SCR->CR_NUM

	SCR->(DbSetOrder(1))
	SCR->(DbSeek(FwXFilial("SCR") + cTipSCR + SCR->CR_NUM))

	cQuery := " SELECT DBM.R_E_C_N_O_ AS RECDBM, SCR.R_E_C_N_O_ AS RECSCR, "
	cQuery += " CR_NIVEL, CR_GRUPO, CR_ITGRP, DBM_XSTATU "
	cQuery += " FROM " + RetSQLName("DBM") +" DBM, " + RetSQLName("SCR") + " SCR "
	cQuery += " WHERE "
	cQuery += " DBM_FILIAL = '" + FwXFilial("DBM") + "' AND "
	cQuery += " CR_FILIAL  = '" + FwXFilial("SCR") + "' AND "
	cQuery += " DBM.D_E_L_E_T_ = ' '  AND "
	cQuery += " SCR.D_E_L_E_T_ = ' '  AND "
	cQuery += " DBM_TIPO = CR_TIPO AND "
	cQuery += " DBM_NUM  = CR_NUM  AND "
	cQuery += " DBM_USER = CR_USER AND "
	cQuery += " DBM_GRUPO = CR_GRUPO AND "
	cQuery += " DBM_ITGRP = DBM_ITGRP AND "
	cQuery += " DBM_TIPO = '" + cTipSCR + "' AND "
	cQuery += " DBM_APROV <> '3' AND " //Aguardando aprovação ou aprovado

	If cTipSCR == "IM"
		cQuery += " CR_NUM LIKE '" + cNumDoc + "%' " // Num. Doc.: Medição + Planilha + Sequencial
	Else
		cQuery += " CR_NUM  = '" + cNumDoc + "' "
	EndIf

	cQuery += " ORDER BY CR_NIVEL, DBM_USER, DBM_GRUPO, DBM_ITGRP "

	DbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAlSCR, .T., .F.)

	While (cAlSCR)->(!(EoF()))
		//Verifica todo o nível atual primeiro
		While (cAlSCR)->(!(EoF())) .And. (cAlSCR)->CR_NIVEL == cNivSCR .And. lAtuNivel
			If !((cAlSCR)->DBM_XSTATU $ "03/05") //Aprovado/Aprovado por outro usuário
				lEncerra := .T.
				Exit
			EndIf
			(cAlSCR)->(DbSkip())
		End 

		//Caso algum item não tenha sido aprovado
		If lEncerra
			Exit
		EndIf

		//Quando nível maior atualiza a variável cNivSCR
		If (cAlSCR)->CR_NIVEL > cNivSCR .And. lAtuNivel
			cNivSCR := (cAlSCR)->CR_NIVEL
			lAtuNivel := .F.
		EndIf

		//Se nível anterior totalmente aprovado atualiza somente o nível seguinte ao atual
		If (cAlSCR)->CR_NIVEL == cNivSCR .And. !lAtuNivel //já atualizou o nível
			DBM->(dbGoTo((cAlSCR)->RECDBM))
			RecLock("DBM", .F.)
			DBM->DBM_XSTATU := "02"
			SCR->(MsUnlock())
			SCR->(DbGoTo((cAlSCR)->RECSCR))
			RecLock("SCR", .F.)
			SCR->CR_STATUS := "02"
			SCR->(MsUnlock())
		EndIf
		(cAlSCR)->(DbSkip())
	End

	(cAlSCR)->(DbCloseArea())

	RestArea(aAreaDBM)
	RestARea(aAreaSCR)

Return Nil
