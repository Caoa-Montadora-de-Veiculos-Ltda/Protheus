#INCLUDE "Protheus.ch"
#Include "TOPCONN.CH"
#Include "TbiConn.ch"


/*/{Protheus.doc} SF2520E
Ponto de entrada na Exclusão da Saida
@type function
@version 12.1.33
@author Victor Ramon DV2
@since 21/11/2024 
@return variant, Lógico
AddLog
@param Tabela a ser registrada
@param registro da tabela
@param Tipo do Documento
@param Documento
@param Serie
@param Cliente/Fornecedor
@param Loja Cliente/Fornecedor
@param Nome
@param valor
@param Parcela
@param Tipo
@param Acao[ Incluir/Alterar/Excluir]
@param CGC
/*/
User Function SF2520E() As Logical

	Local lRet	As Logical

	lRet := .T.

	//Grava log de exclusao - nota
	GrvLogSF2()

	//Grava Log de exclusão - título
	GrvLogTit()

Return lRet
	
/*/{Protheus.doc} GrvLogSF2
Grava log de exclusão na tabela ZH1 - SF2.

@type	static function
@author Rafael Riego
@since 	24/11/2025
/*/
Static Function GrvLogSF2()

	Local aResult	As Array

	If SF2->F2_TIPO <> "N"
		aResult := GetAdvFVal("SA2", {"A2_NOME", "A2_CGC"}, FwXFilial("SA2") + SF2->F2_CLIENTE + SF2->F2_LOJA, 1, {"", ""})
	Else
		aResult := GetAdvFVal("SA1", {"A1_NOME", "A1_CGC"}, FwXFilial("SA1") + SF2->F2_CLIENTE + SF2->F2_LOJA, 1, {"", ""})
	EndIf

	oLog := EVS_LOG_GENERICO():New()
	oLog:AddLog("SF2", SF2->(RecNo()), "DOCUMENTO SAIDA", SF2->F2_DOC, SF2->F2_SERIE, SF2->F2_CLIENTE, SF2->F2_LOJA,;
	aResult[1], SF2->F2_VALBRUT,,, "EXCLUSAO", "Nota fiscal saída excluida", aResult[2])

	FreeObj(oLog)

Return Nil

/*/{Protheus.doc} GrvLogTit
Grava log de exclusão na tabela ZH1 - SE1/SE2.

@type	static function
@author Rafael Riego
@since 	24/11/2025
/*/
Static Function GrvLogTit()

	Local aArea		As Array
	Local cCGC		As Character
	Local cChaveTit	As Character

	//Sem títulos nao precisa gerar log
	If Empty(SF2->F2_DUPL)
		Return Nil
	EndIf

	oLog := EVS_LOG_GENERICO():New()

	If SF2->F2_TIPO <> "N"
		aArea := {SE2->(GetArea()), SA2->(GetArea()), SF2->(GetArea()), GetArea()}
		SE2->(DbSetOrder(6)) //E2_FILIAL + SE2->E2_FILIAL + SE2->E2_FORNECE + SE2->E2_LOJA + SE2->E2_PREFIXO + SE2->E2_NUM + E2_LOJA + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO
		cChaveTit := FwXFilial("SE2") + SF2->F2_CLIENTE + SF2->F2_LOJA + SF2->F2_SERIE + SF2->F2_DUPL
		If SE2->(DbSeek(cChaveTit))
			cCGC := Posicione("SA2", 1, FwXFilial("SA2") + SE2->E2_FORNECE + SE2->E2_LOJA, "A2_CGC")
			While SE2->(!(EoF())) .And. cChaveTit == ;
				SE2->E2_FILIAL + SE2->E2_FORNECE + SE2->E2_LOJA + SE2->E2_PREFIXO + SE2->E2_NUM

				oLog:AddLog("SE2", SE2->(RecNo()), "CONTAS A PAGAR", SE2->E2_NUM, SE2->E2_PREFIXO, SE2->E2_FORNECE, SE2->E2_LOJA,;
				SE2->E2_NOMFOR, SE2->E2_VALOR, SE2->E2_PARCELA, SE2->E2_TIPO, "EXCLUSAO", "Nota titulo a pagar", cCGC)
				SE2->(DbSkip())
			End
		EndIf
	Else
		aArea := {SE1->(GetArea()), SA1->(GetArea()), SF2->(GetArea()), GetArea()}
		SE1->(DbSetOrder(2))
		cChaveTit := FwXFilial("SE1") + SF2->F2_CLIENTE + SF2->F2_LOJA + SF2->F2_SERIE + SF2->F2_DUPL
		If SE1->(DbSeek(cChaveTit, .F.))
			cCGC := Posicione("SA1", 1, FwXFilial("SA1") + SE1->E1_CLIENTE + SE1->E1_LOJA, "A1_CGC")
			While SE1->(!(EoF())) .And. cChaveTit == ;
				SE1->E1_FILIAL + SE1->E1_CLIENTE + SE1->E1_LOJA + SE1->E1_PREFIXO + SE1->E1_NUM

				oLog:AddLog("SE1", SE1->(RecNo()), "CONTAS A RECEBER", SE1->E1_NUM, SE1->E1_PREFIXO, SE1->E1_CLIENTE, SE1->E1_LOJA,;
				SE1->E1_NOMCLI, SE1->E1_VALOR, SE1->E1_PARCELA, SE1->E1_TIPO, "EXCLUSAO", "Nota titulo a receber", cCGC)
				SE1->(DbSkip())
			End
		EndIf
	EndIf
	
	AEval(aArea, {|area| FwRestArea(area)})
	FreeObj(oLog)

Return Nil
