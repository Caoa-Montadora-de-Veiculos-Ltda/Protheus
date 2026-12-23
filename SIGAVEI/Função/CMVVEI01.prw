#Include "totvs.ch"

/*
=====================================================================================
Programa.:              CMVVEI01
Autor....:              TOTVS
Data.....:              12/08/2019
Descricao / Objetivo:   Programa para o Calculo Reverso para venda de veiculos
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              A regra do calculo reverso fica em U_ZVEIF010 (ZVEIF010.tlpp)
=====================================================================================
*/

/*/{Protheus.doc} CMVVEI01
Cálculo reverso do preço do veículo no pedido do SIGAVEI (VEIA060), chamado pela
fórmula do parâmetro MV_MIL0121. A regra fica em U_ZVEIF010; aqui são lidos os
campos do modelo e gravado o resultado. O valor pretendido é o VRK_VALPRE;
quando zerado, usa o valor da tabela de preço (nValorPre da fórmula).
@type Function
@author TOTVS
@since 12/08/2019
@return numeric, Valor unitário do veículo
/*/
User Function CMVVEI01()

Local aArea   := {SA1->(GetArea()),GetArea()}
Local oModel  := FWModelActive()
Local jPar    := JsonObject():New()
Local jRet    := Nil
Local nVlrRet := nValorPre      //Valor Total vindo da tabela de preço (Private da fórmula MV_MIL0121)
Local nValPre := 0

//Valor pretendido informado no pedido; sem ele, usa o valor da tabela de preço
nValPre := FWFldGet("VRK_VALPRE")
If nValPre <= 0
	nValPre := nValorPre
EndIf
nVlrRet := nValPre

jPar["nItem"]    := N
jPar["nValor"]   := nValPre
jPar["cTipVen"]  := FWFldGet("VRJ_TIPVEN")
jPar["cCliente"] := FWFldGet("VRJ_CODCLI")
jPar["cLoja"]    := FWFldGet("VRJ_LOJA")
jPar["cCodMar"]  := FWFldGet("VRK_CODMAR")
jPar["cModVei"]  := FWFldGet("VRK_MODVEI")
jPar["cSegMod"]  := FWFldGet("VRK_SEGMOD")
jPar["cFabMod"]  := FWFldGet("VRK_FABMOD")
jPar["cGrpMod"]  := FWFldGet("VRK_GRUMOD")
jPar["cTpOper"]  := FWFldGet("VRK_OPER")

jRet := U_ZVEIF010(jPar, {|| Vei01AplST()}, {|lDireta| Vei01Carga(lDireta, oModel, jPar)})

If !jRet["lCalculado"] .And. !IsBlind()
	MsgAlert(jRet["cAviso"], "Cálculo reverso")
EndIf

Do Case
Case jRet["cMetodo"] == "DIRETA"
	//Venda Direta convênio 51/00: força atualização da tela
	If jRet["lComissao"]
		oModel:SetValue('MODEL_VRK','VRK_XVLCOM',jRet["nValComis"])
		oModel:SetValue('MODEL_VRK','VRK_XPECOM',jRet["nPercComis"])
	EndIf
	oModel:SetValue('MODEL_VRK','VRK_VALVDA', nValPre           )
	oModel:SetValue('MODEL_VRK','VRK_XBASIP', jRet["nBaseIpi"  ])
	oModel:SetValue('MODEL_VRK','VRK_VALMOV', jRet["nPrecoUnit"])
	//oModel:SetValue('MODEL_VRK','VRK_VALTAB', nValPre           )
	nVlrRet := jRet["nPrecoUnit"]
	MaFisRecal("",FWFldGet("ITEMFISCAL"))  //Recalcula tudo com a tela atualizada

Case jRet["lReverso"]
	//Venda atacado (não Suframa) ou Zona Franca
	nVlrRet := Round(jRet["nPrecoUnit"],2)
	oModel:SetValue('MODEL_VRK','VRK_VALMOV', nVlrRet)
	oModel:SetValue('MODEL_VRK','VRK_VALVDA', nValPre)
	//oModel:SetValue('MODEL_VRK','VRK_VALTAB', nValPre)
	MaFisRecal("",FWFldGet("ITEMFISCAL"))

EndCase

aEval(aArea,{|x| RestArea(x)})

Return nVlrRet

/*/{Protheus.doc} Vei01AplST
Venda direta: grava a base de ICMS ST igual ao valor pretendido e recalcula o item.
@type Function
@author TOTVS
@since 12/08/2019
/*/
Static Function Vei01AplST()

FWFldPut("VRK_XBASST", FWFldGet("VRK_VALPRE"))
MaFisRecal("",FWFldGet("ITEMFISCAL"))

Return

/*/{Protheus.doc} Vei01Carga
Na integração RPC (Autoware), recarrega os itens do pedido na MATXFIS antes do
cálculo atacado/Zona Franca. Fora do RPC o item já está carregado pela tela.
@type Function
@author TOTVS
@since 12/08/2019
@param lDireta, logical, .T. quando a venda é direta (tipo 04)
@param oModel, object, Modelo ativo do VEIA060
@param jPar, json, Parâmetros do cálculo (nItem é atualizado)
@return array, Exceção fiscal do item (MaExcecao), ou Nil quando não recarrega
/*/
Static Function Vei01Carga(lDireta, oModel, jPar)

Local aExcecao := Nil
Local cTes     := ""
Local nY       := 0

//O PE do IPI calcula a comissão sobre VRK_VALVDA: precisa estar gravado antes do ajuste
If lDireta
	oModel:SetValue('MODEL_VRK','VRK_VALVDA',jPar["nValor"])
EndIf

If !lDireta .And. Upper(Alltrim(FunName())) == "RPC" .And. Len(aItens) <> 0
	cTes := MaFisRet(N,"IT_TES")
	N    := oModel:GetValue("MODEL_VRK","ITEMFISCAL")

	SF4->(DbSetOrder(1))
	SF4->(DbSeek(xFilial("SF4")+cTes))

	MaFisClear()
	For nY := 1 To N
		SB1->(DbSetOrder(1))
		SB1->(DbSeek(xFilial("SB1")+Alltrim(aItens[nY][4][2])+Alltrim(aItens[nY][5][2])))

		MaFisIniLoad(nY								,;
					{ SB1->B1_COD					,; // IT_PRODUTO
			 		cTes							,; // IT_TES
			 		Space(TamSX3("D1_CODISS")[1])	,; // IT_VALISS - Valor do ISS do item sem aplicar o arredondamento
			 		1								,; // IT_QUANT - Quantidade do Item
			 		""								,; // IT_NFORI - Numero da NF Original
			 		""								,; // IT_SERORI - Serie da NF Original
			 		SB1->(RecNo()) 					,; // IT_RECNOSB1
			 		SF4->(RecNo()) 					,; // IT_RECNOSF4
			 		0 })        					   //IT_RECORI

		MaFisTes(cTes,SF4->(RecNo()),nY)
		MaFisLoad("IT_PRODUTO"  , SB1->B1_COD , nY) ; MaFisLoad("IT_QUANT"    , 1           , nY)
		MaFisLoad("IT_TES"      , cTes	      , nY) ; MaFisLoad("IT_PRCUNI"   , jPar["nValor"], nY)
		MaFisLoad("IT_VALMERC"  , jPar["nValor"], nY) ; MaFisEndLoad(nY,1)
		MaFisRecal("",nY)
		aExcecao := MaExcecao(N)
	Next

	jPar["nItem"] := N
EndIf

Return aExcecao
