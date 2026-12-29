#INCLUDE "Protheus.ch"
#Include "TOPCONN.CH"
#Include "TbiConn.ch"


/*/{Protheus.doc} MT103EXC
Ponto de entrada na Exclusão da Nota Entrada
@type function
@version 12.1.33
@author Victor Ramon DV2
@since 22/11/2024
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
User Function MT103EXC()
	Local lRET      := .T.
	Local cNF       := CNFISCAL                      // PEGA A NF QUE ESTA SENDO DIGITADA
	Local cSer      := CSERIE                        // PEGA SERIE
	Local cCliFor   := SF1->F1_FORNECE               // PEGA CLIENTE
	Local cLoja     := SF1->F1_LOJA                  // PEGA LOJA
	Local cNome     := ""
	Local nValor    := SF1->F1_VALBRUT
	Local cCGC	    := ""

	If SF1->F1_TIPO <> "D" .AND. SF1->F1_TIPO <> "B"
		cNome := Posicione("SA2",1,xFilial("SA2")+SF1->F1_FORNECE+SF1->F1_LOJA,"A2_NOME")
		cCGC  := Posicione("SA2",1,xFilial("SA2")+SF2->F2_CLIENTE+SF2->F2_LOJA,"A2_CGC")
	Else
		cNome := Posicione("SA1",1,xFilial("SA1")+SF1->F1_FORNECE+SF1->F1_LOJA,"A1_NOME")
		cCGC  := Posicione("SA1",1,xFilial("SA1")+SF2->F2_CLIENTE+SF2->F2_LOJA,"A1_CGC")
	EndIf

	oLog     := EVS_LOG_GENERICO():New()
	oLog:AddLog("SF1", SF1->(RECNO()), "DOCUMENTO ENTRADA", cNF,cSer,cCliFor,cLoja,cNome,nValor,,,"EXCLUSAO", "Nota fiscal entrada excluida",cCGC)
	FREEOBJ( oLog )

Return lRET


