#Include "Totvs.ch"

/*/{Protheus.doc} M460IREN
    Ponto de entrada M460IREN calcula o valor de IRRF.
    Este PE está posicionado no momento da gravação do SE1.
@type    user function
@Autor   FSW - SP  
@since   25/04/2026
@version 12.1.2410
@return  ParamixB
/*/
User Function M460IREN()
    //Declarando variáveis    
    Private cFilNF      := SF2->F2_FILIAL
    Private cDoc        := AllTrim(SF2->F2_DOC)
    Private cSerie      := AllTrim(SF2->F2_SERIE)
    Private cCliFo      := AllTrim(SF2->F2_CLIENTE)
    Private cLoja       := AllTrim(SF2->F2_LOJA)
    Private cTipo       := AllTrim(SF2->F2_TIPO)    
    Private cEspecie    := AllTrim(SF2->F2_ESPECIE)   
    Private cVend       := AllTrim(SF2->F2_VEND1)
    Private cCondPgto   := AllTrim(SF2->F2_COND)
    Private cNumPed     := AllTrim(SC5->C5_NUM)

    //Se o customizado existe executar
    If FindFunction("U_F01PEC01")
        U_F01PEC01()
     EndIf              
    

Return ParamixB
