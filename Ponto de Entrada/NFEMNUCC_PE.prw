#include "totvs.ch"
/*
=====================================================================================
Programa.:              NFEMNUCC 
Autor....:              Joni Lima
Data.....:              23/07/2019
Descricao / Objetivo:   PE cria botão na tela de carta de correção
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos - GAP 678
Obs......:              F2_IDCCE  
=====================================================================================
*/ 
User Function NFEMNUCC()

	Local aRet := {}

	If FindFunction("U_ZGFEF008")
		aAdd(aRet,{"Alterar Info Frete"   ,"U_ZGFEF008",	0, 2 })
		aAdd(aRet,{"Alterar Peso no Frete","U_ZGFEF009",	0, 2 })		
	EndIF

Return aRet
