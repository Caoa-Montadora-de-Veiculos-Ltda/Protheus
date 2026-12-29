#Include "TOTVS.CH"
#Include "FWMVCDEF.CH"

/*/{Protheus.doc} CTA100MNU

Ponto de Entrada Incluir Botoes na Manutencao de Contratos

@type function 
@author Gilvan Reis
@since 07/10/2025

@see ZCOMF015
/*/

User Function CTA100MNU()

	aAdd(aRotina,{"Trilha Segurança","U_fgetela()",0,5,58})
	AAdd(aRotina,{'Audit Trail Cabeçalho do Contrato',				"U_ZGENAUDIT('CN9', CN9->(RECNO()))",						0,	2,	0,	Nil})
	
	If Findfunction("u_F0226901") // Cadastro Percentual de Frete -> Chamado 269 TOTVS
        
        aAdd(aRotina,{"Manut. Perc. de Frete","u_F0226901()", 0 , 4, 0 , Nil})
		aAdd(aRotina,{"Inclui Perc. de Frete","u_F022691B()", 0 , 4, 0 , Nil})		
	
   
    EndIf
	
Return aRotina

/*
	Chama a rotina para exibir a tela da trilha
*/
User function fgetela()

	U_ZCOMF015("CT" , 2 , .T., Substr(CN9->CN9_NUMERO,7,9))

Return Nil
