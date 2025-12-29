/*/{Protheus.doc} ZFATF032
Função para a leitura do arquivo .txt "Posição de Limites" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
@type user function
@author Victor Gisoldi Matos
@since 19/12/2025
@version 1.0
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
    POSLIMITE_MMMM_DDMMAAAA
    MMMM = código da montadora no sistema Floor Plan
    DDMMAAAA = data da posição de limite
@see Manual técnico Floor Plan
/*/
User Function ZFATF032(_lJob)

Local cConteudo := ""

//Definindo o arquivo a ser lido
oFile := FWFileReader():New("C:\TOTVS\Arquivo.txt")
 
//Se o arquivo pode ser aberto
If (oFile:Open())
 
    //Se não for fim do arquivo
    If ! (oFile:EoF())
        cConteudo  := oFile:FullRead()
         
        Alert(cConteudo)
    EndIf
     
    //Fecha o arquivo e finaliza o processamento
    oFile:Close()
EndIf

    // Retorna array com as linhas do arquivo
Return cConteudo
